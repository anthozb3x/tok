import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../morceau/morceau_view_model.dart';
import '../navigation/navigation_view_model.dart';
import '../reglages/reglages_view_model.dart';
import '../services.dart';
import 'controle_etat.dart';

export 'controle_etat.dart';

final controleProvider = NotifierProvider<ControleViewModel, EtatControle>(ControleViewModel.new);

/// Passe en revue les mesures douteuses d'un morceau, une par une.
class ControleViewModel extends Notifier<EtatControle> {
  Seance? _ecoute;
  Duration _depuis = Duration.zero;
  int _rang = 1;
  int _total = 1;

  @override
  EtatControle build() {
    final abonnement = ref.read(sourceNotesProvider).gestes.listen(_recevoir);
    ref.onDispose(abonnement.cancel);
    return const ControleFerme();
  }

  Verification? get _verification => switch (state) {
    final Verification v => v,
    _ => null,
  };
  DepotMorceaux get _depot => ref.read(depotMorceauxProvider);

  /// Commence par le doute de [mesure], s'il y en a un.
  Future<void> ouvrir(IdMorceau id, {int? mesure}) async {
    final ouvert = await _depot.ouvrir(id);
    if (ouvert == null) return;
    _rang = 1;
    _total = ouvert.relecture.aVerifier.length;
    _montrer(ouvert, mesure: mesure);
    ref.read(navigationProvider.notifier).aller(const LieuControle());
  }

  void _montrer(MorceauOuvert ouvert, {int? mesure, String? message}) {
    final reste = ouvert.relecture.aVerifier;
    if (reste.isEmpty) {
      state = ControleFini(ouvert);
      return;
    }
    state = Verification(
      ouvert: ouvert,
      doute: reste.firstWhere((d) => d.mesure == mesure, orElse: () => reste.first),
      rang: _rang.clamp(1, _total),
      total: _total,
      message: message,
    );
  }

  /// « C'est bon comme ça. »
  Future<void> valider() async {
    final v = _verification;
    if (v == null) return;
    _taire();
    final relecture = v.ouvert.relecture.valider(v.doute);
    await _depot.garderRelecture(v.ouvert.id, relecture);
    _rang++;
    _montrer(v.ouvert.avecRelecture(relecture));
  }

  Future<void> quitter() async {
    _taire();
    final ouvert = switch (state) {
      Verification(:final ouvert) ||
      SuiviDeLaPhoto(:final ouvert) ||
      ControleFini(:final ouvert) => ouvert,
      ControleFerme() => null,
    };
    state = const ControleFerme();
    if (ouvert == null) return;
    // Le livre relit le morceau : ses notes ont pu changer.
    await ref.read(morceauProvider.notifier).ouvrir(ouvert.id);
    ref.read(navigationProvider.notifier).aller(const LieuMorceau());
  }

  // L'écoute.

  void ecouter() {
    final v = _verification;
    if (v == null) return;
    _taire();
    _jouer(v.ouvert.morceau, v.passage, mesure: v.doute.mesure);
  }

  /// Tout le morceau, en suivant la photo.
  void suivreLaPhoto() {
    if (state case ControleFini(:final ouvert)) {
      state = SuiviDeLaPhoto(ouvert, mesure: 1);
      _jouer(ouvert.morceau, ouvert.morceau.passages.first);
    }
  }

  /// « Cette note est fausse », en suivant la photo : la mesure devient un doute.
  Future<void> signaler() async {
    if (state case SuiviDeLaPhoto(:final ouvert, :final mesure)) {
      _taire();
      final relecture = ouvert.relecture.signaler(mesure, Main.droite);
      await _depot.garderRelecture(ouvert.id, relecture);
      _rang = _total = 1;
      _montrer(ouvert.avecRelecture(relecture), mesure: mesure);
    }
  }

  void arreter() {
    if (state case SuiviDeLaPhoto(:final ouvert)) {
      _taire();
      state = ControleFini(ouvert);
    }
  }

  void _jouer(Morceau morceau, Passage passage, {int? mesure}) {
    _ecoute = ref.read(preparerSeanceProvider)(
      morceau,
      passage: passage,
      mode: Mode.ecouter,
      mains: MainsJouees.lesDeux,
      vitesse: Vitesse.depart,
      reglages: ref.read(reglagesProvider),
      mesure: mesure,
    );
    _entendre(_ecoute!.demarrer());
  }

  bool get ecoute => _ecoute != null;

  /// Appelé par la Vue à chaque image pendant l'écoute.
  void avancer() => _entendre(_ecoute?.avancer() ?? const []);

  void _entendre(List<EvenementJeu> evenements) {
    if (evenements.isEmpty) return;
    ref.read(faireSonnerProvider)(evenements, metronome: false);
    final position = _ecoute?.position ?? 0;
    final passage = _ecoute?.demande.passage;
    if (evenements.any((e) => e is SeanceFinie)) _ecoute = null;
    switch (state) {
      case final Verification v:
        state = v.copie(tok: _touches(v.tok, evenements), message: v.message);
      case SuiviDeLaPhoto(:final ouvert, :final tok) when passage != null:
        state = SuiviDeLaPhoto(
          ouvert,
          mesure: passage.mesureA(position).numero,
          tok: _touches(tok, evenements),
        );
        if (_ecoute == null) _enchainer(ouvert, passage);
      case _:
    }
  }

  void _enchainer(MorceauOuvert ouvert, Passage fini) {
    final suivant = ouvert.morceau.passages.elementAtOrNull(fini.numero);
    if (suivant == null) {
      state = ControleFini(ouvert);
    } else {
      _jouer(ouvert.morceau, suivant);
    }
  }

  static Set<Hauteur> _touches(Set<Hauteur> avant, List<EvenementJeu> evenements) {
    final tok = {...avant};
    for (final e in evenements) {
      if (e is TokJoue) tok.add(e.note.hauteur);
      if (e is TokRelache) tok.remove(e.note.hauteur);
    }
    return tok;
  }

  void _taire() {
    final ecoute = _ecoute;
    _ecoute = null;
    _entendre(ecoute?.pause() ?? const []);
  }

  // La correction.

  void corriger() {
    final v = _verification;
    if (v == null) return;
    _taire();
    _depuis = ref.read(horlogeProvider).maintenant;
    state = v.copie(
      brouillon: () => Brouillon.de(
        v.ouvert.morceau,
        mesure: v.doute.mesure,
        main: v.doute.main,
        note: v.doute.note,
      ),
    );
  }

  void _recevoir(Geste geste) {
    if (geste is NoteJouee && geste.enfoncee && geste.heure > _depuis) {
      modifier((b) => b.changerHauteur(geste.hauteur));
    }
  }

  void modifier(Brouillon Function(Brouillon) geste) {
    final v = _verification;
    if (v case Verification(:final brouillon?, occupe: false)) {
      state = v.copie(brouillon: () => geste(brouillon));
    }
  }

  void choisir(int rang) => modifier((b) => b.choisir(rang));
  void changerDuree(Beat duree) => modifier((b) => b.changerDuree(duree));

  /// Revient d'un geste, puis quitte la correction quand il n'y en a plus.
  void annuler() {
    final v = _verification;
    if (v == null || v.occupe) return;
    state = v.copie(brouillon: () => v.brouillon?.precedent);
  }

  Future<void> validerLaMesure() async {
    final v = _verification;
    final brouillon = v?.brouillon;
    if (v == null || brouillon == null || v.occupe) return;
    if (!brouillon.change) {
      state = v.copie(brouillon: () => null);
      return;
    }
    state = v.copie(occupe: true);
    final echec = await ref.read(corrigerMesureProvider)(v.ouvert, brouillon);
    if (echec != null) {
      state = v.copie(
        occupe: false,
        message: 'Je n’ai pas pu écrire la correction. ${echec.message}',
      );
      return;
    }
    await _relire(v.ouvert.id, mesure: v.doute.mesure);
  }

  Future<void> _relire(IdMorceau id, {int? mesure}) async {
    final ouvert = await _depot.ouvrir(id);
    if (ouvert == null) return;
    final encore = ouvert.relecture.aVerifier.any((d) => d.mesure == mesure);
    if (!encore) _rang++;
    _montrer(
      ouvert,
      mesure: mesure,
      message: encore ? 'C’est écrit, mais la mesure ne tombe toujours pas juste.' : null,
    );
  }

  /// Annule la dernière correction écrite.
  Future<void> annulerLaCorrection() async {
    if (state case ControleFini(:final ouvert)) {
      final echec = await ref.read(corrigerMesureProvider).annuler(ouvert);
      if (echec != null) {
        state = ControleFini(ouvert, message: 'Je n’ai pas pu annuler. ${echec.message}');
        return;
      }
      _rang = _total;
      await _relire(ouvert.id);
    }
  }
}
