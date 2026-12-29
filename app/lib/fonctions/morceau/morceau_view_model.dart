import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_application/tok_application.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../reglages/reglages_view_model.dart';
import '../services.dart';
import 'morceau_etat.dart';
import 'suivi_du_jeu.dart';

final morceauProvider = NotifierProvider<MorceauViewModel, EtatMorceau>(MorceauViewModel.new);

/// Le morceau ouvert : le livre, le jeu, la pause et le bilan.
class MorceauViewModel extends Notifier<EtatMorceau> {
  Seance? _seance;
  SuiviDuJeu? _suivi;
  int? _mesure;
  Duration _depart = Duration.zero;

  /// Rejouer toutes les prises, l'une après l'autre.
  bool _enchainer = false;
  late final _compteur = CompteurDeJeu(ref.read(horlogeProvider));

  @override
  EtatMorceau build() {
    final gestes = ref.read(sourceNotesProvider).gestes.listen(_recevoir);
    final materiel = ref.read(priseMidiProvider).evenements.listen(_brancher);
    ref.onDispose(gestes.cancel);
    ref.onDispose(materiel.cancel);
    return const AucunMorceau();
  }

  MorceauPose? get _pose => switch (state) {
    final MorceauPose p => p,
    _ => null,
  };

  Future<void> ouvrir(IdMorceau id, {int? passage}) async {
    _quitterLeJeu();
    final pupitre = await ref.read(ouvrirMorceauProvider)(id);
    if (pupitre == null) {
      state = const AucunMorceau(introuvable: true);
      return;
    }
    final mains = pupitre.morceau.mains.contains(Main.droite)
        ? MainsJouees.droite
        : MainsJouees.gauche;
    state = MorceauPose(
      pupitre: pupitre,
      numero: passage ?? pupitre.disque.prochain,
      mains: mains,
      vitesse: ref.read(reglagesProvider).tempoDeDepart,
    );
  }

  /// Le morceau est supprimé : s'il était ouvert, on le range.
  void oublier(IdMorceau id) {
    if (_pose?.pupitre.ouvert.id != id) return;
    _quitterLeJeu();
    state = const AucunMorceau();
  }

  // Le livre.

  void pageSuivante() => _tourner(1);
  void pagePrecedente() => _tourner(-1);

  void _tourner(int sens) {
    final pose = _pose;
    if (pose == null || pose.phase is! AuLivre) return;
    final numero = pose.numero + sens;
    if (numero < 1 || numero > pose.morceau.passages.length) return;
    state = pose.copie(numero: numero);
  }

  void changerDeMains([MainsJouees? mains]) {
    final pose = _pose;
    if (pose == null || pose.phase is EnJeu) return;
    // Une autre main, c'est une autre partie : la séance en pause est perdue.
    _seance = null;
    state = pose.copie(mains: mains ?? pose.mains.suivante);
  }

  void changerDeVitesse([Vitesse? vitesse]) {
    final pose = _pose;
    if (pose == null) return;
    final nouvelle = vitesse ?? pose.vitesse.suivante;
    if (pose.phase is EnJeu && !(_seance?.changerVitesse(nouvelle) ?? true)) return;
    if (pose.phase is EnPause) _seance?.changerVitesse(nouvelle);
    state = pose.copie(vitesse: nouvelle);
  }

  void auLivre() {
    _quitterLeJeu();
    final pose = _pose;
    if (pose != null) state = pose.copie(phase: const AuLivre());
  }

  /// Après une prise gravée, le prochain passage à travailler.
  void passageSuivant() {
    final pose = _pose;
    if (pose == null) return;
    final dernier = pose.numero == pose.morceau.passages.length;
    state = pose.copie(
      phase: const AuLivre(),
      numero: dernier ? pose.pupitre.disque.prochain : pose.numero + 1,
    );
  }

  // Le jeu.

  void ecouter() => _lancer(Mode.ecouter);
  void apprendre({int? mesure}) => _lancer(Mode.apprendre, mesure: mesure);
  void prise() => _lancer(Mode.prise);

  /// Fait entendre tout le morceau, avec la force des prises gravées.
  void reecouterLesPrises() {
    final pose = _pose;
    if (pose == null) return;
    state = pose.copie(numero: 1);
    _lancer(Mode.ecouter, enchainer: true);
  }

  void _lancer(Mode mode, {int? mesure, bool enchainer = false}) {
    _quitterLeJeu();
    final pose = _pose;
    if (pose == null) return;
    try {
      _mesure = mesure;
      _enchainer = enchainer;
      _seance = ref.read(preparerSeanceProvider)(
        pose.morceau,
        passage: pose.passage,
        mode: mode,
        mains: pose.mains,
        vitesse: pose.vitesse,
        reglages: ref.read(reglagesProvider),
        mesure: mesure,
        gravable: pose.doute == null,
      );
    } on SeanceImpossible catch (e) {
      state = pose.copie(phase: const AuLivre(), message: e.message);
      return;
    }
    final suivi = _suivi = SuiviDuJeu(pose.morceau, _seance!.demande);
    _depart = ref.read(horlogeProvider).maintenant;
    state = pose.copie(phase: suivi.depart);
    _traiter(_seance!.demarrer());
  }

  /// Où en est la musique, en noires. Lue par la Vue à chaque image.
  double get position => _seance?.position ?? 0;

  /// Appelé par la Vue à chaque image.
  void avancer() {
    final seance = _seance;
    final suivi = _suivi;
    if (seance == null || suivi == null || _pose?.phase is! EnJeu) return;
    _traiter(seance.avancer());
    if (_pose?.phase case final EnJeu jeu) {
      final apaise = suivi.apaiser(jeu, ref.read(horlogeProvider).maintenant);
      if (!identical(apaise, jeu)) state = _pose!.copie(phase: apaise);
    }
  }

  void _recevoir(Geste geste) {
    // La touche qui a lancé la séance n'en fait pas partie.
    if (geste is! NoteJouee || !geste.enfoncee || geste.heure <= _depart) return;
    if (_pose?.phase is EnJeu) _traiter(_seance!.jouer(geste.hauteur, geste.force));
  }

  void _traiter(List<EvenementJeu> evenements) {
    final pose = _pose;
    if (evenements.isEmpty || pose == null) return;
    _compteur.signe();
    ref.read(faireSonnerProvider)(
      evenements,
      metronome: ref.read(reglagesProvider).metronome,
      intensites: _enchainer ? pose.pupitre.disque.forces(pose.morceau, pose.numero) : const {},
    );
    if (pose.phase case final EnJeu jeu) {
      final maintenant = ref.read(horlogeProvider).maintenant;
      state = pose.copie(phase: _suivi!.suivre(jeu, evenements, maintenant));
    }
    final fin = evenements.whereType<SeanceFinie>().firstOrNull;
    final grave = evenements.whereType<PassageGrave>().firstOrNull;
    if (grave != null) {
      _graver(grave.prise);
    } else if (fin != null) {
      _finir(fin.resultat);
    }
  }

  void _finir(Resultat? resultat) {
    _rangerLeTemps();
    final pose = _pose!;
    if (resultat != null) {
      final mode = _seance!.demande.mode;
      state = pose.copie(
        phase: AuBilan(mode: mode, resultat: resultat),
      );
    } else if (_enchainer && pose.numero < pose.morceau.passages.length) {
      state = pose.copie(numero: pose.numero + 1);
      _lancer(Mode.ecouter, enchainer: true);
    }
  }

  void _graver(Prise prise) {
    _rangerLeTemps();
    final pose = _pose!;
    final complet = pose.pupitre.disque.complet;
    // L'écran n'attend pas le disque dur : le calcul est immédiat, l'écriture suit.
    final gravure = pose.pupitre.disque.graver(prise, ref.read(calendrierProvider).aujourdhui);
    unawaited(ref.read(graverPriseProvider)(pose.pupitre, prise));
    state = pose.copie(
      pupitre: pose.pupitre.avecDisque(gravure.disque),
      phase: gravure.disque.complet && !complet
          ? const ToutEstGrave()
          : PriseGravee(prise: prise, meilleure: gravure.meilleure),
    );
  }

  /// « Cette note est fausse. » La mesure en cours est à vérifier.
  void signaler() {
    final pose = _pose;
    if (pose?.phase is! EnJeu) return;
    final ouvert = pose!.pupitre.ouvert;
    final mesure = pose.passage.mesureA(position).numero;
    final main = (pose.phase as EnJeu).courantes.firstOrNull?.main ?? Main.droite;
    final relecture = ouvert.relecture.signaler(mesure, main);
    unawaited(ref.read(depotMorceauxProvider).garderRelecture(ouvert.id, relecture));
    state = pose.copie(
      pupitre: Pupitre(ouvert.avecRelecture(relecture), pose.pupitre.disque),
      message: 'C’est noté, mesure $mesure. On la vérifiera ensemble.',
    );
  }

  // La pause.

  void pause({bool debranche = false}) {
    final pose = _pose;
    if (pose?.phase case final EnJeu jeu when !jeu.fini) {
      final mesure = pose!.passage.mesureA(position).numero;
      _traiter(_seance!.pause());
      _rangerLeTemps();
      state = pose.copie(
        phase: EnPause(jeu: jeu, mesure: mesure, debranche: debranche),
      );
    }
  }

  void reprendre() {
    final pose = _pose;
    if (pose?.phase case final EnPause pause) {
      final seance = _seance;
      // Une main ou un mode changé pendant la pause : on repart du début.
      if (seance == null) return _lancer(pause.jeu.mode, mesure: _mesure);
      final suivi = _suivi!;
      _depart = ref.read(horlogeProvider).maintenant;
      state = pose!.copie(
        phase: seance.demande.auTempo ? suivi.depart : pause.jeu.copie(tok: const {}),
      );
      _traiter(seance.reprendre());
    }
  }

  void recommencer() {
    final mode = switch (_pose?.phase) {
      EnPause(:final jeu) => jeu.mode,
      EnJeu(:final mode) || AuBilan(:final mode) => mode,
      _ => null,
    };
    if (mode != null) _lancer(mode, mesure: _mesure);
  }

  void _brancher(EvenementMateriel e) {
    switch (e) {
      case ClavierDebranche():
        pause(debranche: true);
      case ClavierBranche():
        if (_pose?.phase case final EnPause p when p.debranche) {
          state = _pose!.copie(phase: p.rebranche);
        }
    }
  }

  void _quitterLeJeu() {
    final seance = _seance;
    if (seance != null) {
      ref.read(faireSonnerProvider)(seance.pause(), metronome: false);
    }
    _seance = null;
    _suivi = null;
    _rangerLeTemps();
  }

  void _rangerLeTemps() => unawaited(ref.read(compterLeJeuProvider)(_compteur.arreter()));
}
