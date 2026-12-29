import '../partition/morceau.dart';
import '../partition/valeurs.dart';
import 'evenements.dart';
import 'juges.dart';
import 'ligne_de_temps.dart';
import 'valeurs_jeu.dart';

enum EtatSeance { prete, enCours, enPause, finie }

/// Ce qu'on demande à une séance.
class Demande {
  const Demande({
    required this.passage,
    required this.mode,
    this.mains = MainsJouees.droite,
    this.vitesse = Vitesse.depart,
    this.mesure,
    this.decompte = true,
    this.attendre = true,
    this.gravable = true,
  });

  final Passage passage;
  final Mode mode;
  final MainsJouees mains;
  final Vitesse vitesse;

  /// Pour ne travailler qu'une mesure du passage.
  final int? mesure;

  /// Une mesure pour rien avant de partir.
  final bool decompte;

  /// Sans attendre, « apprendre » avance au tempo comme une prise, mais ne grave rien.
  final bool attendre;

  /// Faux si une mesure du passage est à vérifier : la prise se joue, mais ne se grave pas.
  final bool gravable;

  bool get auTempo => mode == Mode.prise || (mode == Mode.apprendre && !attendre);
}

/// Pourquoi une séance ne peut pas démarrer.
class SeanceImpossible implements Exception {
  const SeanceImpossible(this.mains);
  final MainsJouees mains;

  String get message => switch (mains) {
    MainsJouees.droite => 'La main droite ne joue pas ici.',
    MainsJouees.gauche => 'La main gauche ne joue pas ici.',
    MainsJouees.lesDeux => 'Il n’y a rien à jouer ici.',
  };
}

/// Une partie jouée sur un passage. Elle reçoit l'heure et les notes, et répond par des
/// événements : la même partie donne toujours le même résultat.
class Seance {
  /// Lève [SeanceImpossible] si la main choisie n'a rien à jouer.
  Seance(Morceau morceau, this.demande, this._horloge)
    : _tempoMorceau = morceau.tempo,
      _vitesse = demande.vitesse,
      _mesures = [
        for (final m in demande.passage.mesures)
          if (demande.mesure == null || m.numero == demande.mesure) m,
      ] {
    if (_mesures.isEmpty) throw ArgumentError.value(demande.mesure, 'mesure');
    _notes = [
      for (final n in morceau.notesDe(demande.passage))
        if (demande.mesure == null || n.mesure == demande.mesure) n,
    ];
    final aJouer = _notes.where((n) => !n.petite && demande.mains.comprend(n.main));
    if (demande.mode != Mode.ecouter && aJouer.isEmpty) throw SeanceImpossible(demande.mains);
  }

  final Demande demande;
  final Horloge _horloge;
  final Tempo _tempoMorceau;
  final List<Mesure> _mesures;
  late final List<Note> _notes;

  EtatSeance _etat = EtatSeance.prete;
  Vitesse _vitesse;
  late LigneDeTemps _temps;
  Juge? _juge;

  /// Ce que Tok fera, dans l'ordre du temps.
  final _agenda = <(double, EvenementJeu)>[];
  final _sonnent = <Note>{};
  double _limite = double.infinity;
  double _arret = 0;

  EtatSeance get etat => _etat;
  Vitesse get vitesse => _vitesse;
  double get _debut => _mesures.first.debut.valeur;
  double get _fin => _mesures.last.fin.valeur;

  List<Note> get _miennes => [
    for (final n in _notes)
      if (demande.mains.comprend(n.main)) n,
  ];

  /// Où on en est, en noires. Négatif pendant un décompte en tête de morceau.
  /// En mode apprendre, elle s'arrête au pas attendu.
  double get position {
    if (_etat == EtatSeance.prete) return _debut;
    if (_etat != EtatSeance.enCours) return _arret;
    final p = _temps.position(_horloge.maintenant);
    return p > _limite ? _limite : p;
  }

  /// Le pas à jouer, en mode apprendre.
  Pas? get attendu => switch (_juge) {
    final JugeApprendre j => j.attendu,
    _ => null,
  };

  List<EvenementJeu> demarrer() {
    if (_etat != EtatSeance.prete) return const [];
    return _partir(_debut);
  }

  List<EvenementJeu> _partir(double depuis) {
    _etat = EtatSeance.enCours;
    _agenda.clear();
    _limite = double.infinity;
    final tempo = _vitesse.de(_tempoMorceau);
    final maintenant = _horloge.maintenant;
    if (demande.mode == Mode.ecouter) {
      _temps = LigneDeTemps(depart: depuis, heure: maintenant, tempo: tempo);
      _planifier(_notes, depuis, _fin);
    } else if (demande.auTempo) {
      final avant = demande.decompte ? _mesures.first.dureeAttendue.valeur : 0;
      _temps = LigneDeTemps(depart: _debut - avant, heure: maintenant, tempo: tempo);
      _juge = JugePrise(_miennes, _temps);
      if (demande.decompte) _decompter();
      _planifier(_autreMain, _debut, _fin);
    } else {
      final juge = _juge ??= JugeApprendre(_miennes);
      _attendre(juge as JugeApprendre, depuis);
    }
    return avancer();
  }

  Iterable<Note> get _autreMain => _notes.where((n) => !demande.mains.comprend(n.main));

  /// Tok joue l'autre main de [depuis] jusqu'au pas suivant, puis attend.
  void _attendre(JugeApprendre juge, double depuis) {
    _temps = LigneDeTemps(
      depart: depuis,
      heure: _horloge.maintenant,
      tempo: _vitesse.de(_tempoMorceau),
    );
    _limite = juge.attendu?.debut.valeur ?? _fin;
    _agenda.removeWhere((a) => a.$2 is TokJoue || a.$2 is Battement);
    _planifier(_autreMain, depuis, _limite);
  }

  void _planifier(Iterable<Note> notes, double de, double a) {
    for (final n in notes) {
      final debut = n.debut.valeur;
      if (debut < de - Pas.ecart || debut >= a - Pas.ecart) continue;
      _agenda
        ..add((debut, TokJoue(n)))
        ..add((debut + n.resonance.valeur, TokRelache(n)));
    }
    for (final m in _mesures) {
      for (var t = 0; t * m.unTemps.valeur < m.duree.valeur - Beat.ecartNul; t++) {
        final quand = m.debut.valeur + t * m.unTemps.valeur;
        if (quand >= de && quand < a) _agenda.add((quand, Battement(premier: t == 0)));
      }
    }
    _ranger();
  }

  void _decompter() {
    final m = _mesures.first;
    for (var t = 0; t < m.temps; t++) {
      _agenda.add((
        _temps.depart + t * m.unTemps.valeur,
        Battement(premier: t == 0, decompte: t + 1),
      ));
    }
  }

  /// À la même heure, on relâche avant de rejouer, et le grave passe devant.
  void _ranger() {
    int rang(EvenementJeu e) => switch (e) {
      TokRelache(:final note) => note.hauteur.midi,
      Battement() => 200,
      TokJoue(:final note) => 300 + note.hauteur.midi,
      _ => 500,
    };
    _agenda.sort((a, b) {
      final temps = a.$1.compareTo(b.$1);
      return temps != 0 ? temps : rang(a.$2) - rang(b.$2);
    });
  }

  /// À appeler souvent : rend tout ce qui est arrivé depuis la dernière fois.
  List<EvenementJeu> avancer() {
    if (_etat != EtatSeance.enCours) return const [];
    final maintenant = _horloge.maintenant;
    // Les fins de note dépassent la limite : elles suivent l'heure, pas l'attente.
    final ici = _temps.position(maintenant) + 1e-6;
    final evenements = <EvenementJeu>[];
    while (_agenda.isNotEmpty && _agenda.first.$1 <= ici) {
      final (_, e) = _agenda.removeAt(0);
      if (e is TokJoue) _sonnent.add(e.note);
      if (e is TokRelache && !_sonnent.remove(e.note)) continue;
      evenements.add(e);
    }
    evenements.addAll(_juge?.avancer(maintenant) ?? const []);
    if (_estFinie(ici)) evenements.addAll(_finir());
    return evenements;
  }

  bool _estFinie(double ici) {
    if (_juge is JugeApprendre) return _juge!.fini && _agenda.isEmpty;
    return ici >= _fin && (_juge?.fini ?? true);
  }

  List<EvenementJeu> _finir() {
    _arret = _fin;
    _etat = EtatSeance.finie;
    final resultat = _juge?.resultat;
    final grave =
        demande.mode == Mode.prise &&
        demande.mesure == null &&
        demande.gravable &&
        (resultat?.score.grave ?? false);
    return [
      ..._taire(),
      SeanceFinie(resultat),
      if (grave)
        PassageGrave(
          Prise(
            passage: demande.passage.numero,
            score: resultat!.score,
            mains: demande.mains,
            vitesse: _vitesse,
            intensites: _juge!.intensites,
          ),
        ),
    ];
  }

  List<EvenementJeu> _taire() {
    final fins = [for (final n in _sonnent) TokRelache(n)];
    _sonnent.clear();
    return fins;
  }

  List<EvenementJeu> jouer(Hauteur hauteur, [Force force = Force.moyenne]) {
    final juge = _juge;
    if (_etat != EtatSeance.enCours || juge == null) return const [];
    final avant = avancer();
    if (_etat != EtatSeance.enCours) return avant;
    final evenements = juge.jouer(hauteur, force, _horloge.maintenant);
    if (juge is JugeApprendre && evenements.lastOrNull is PasReussi) {
      _attendre(juge, (evenements.last as PasReussi).pas.debut.valeur);
    }
    return [...avant, ...evenements, ...avancer()];
  }

  List<EvenementJeu> pause() {
    if (_etat != EtatSeance.enCours) return const [];
    _arret = position;
    _etat = EtatSeance.enPause;
    return _taire();
  }

  /// Une prise repart du début, après un décompte. Le reste continue où il en était.
  List<EvenementJeu> reprendre() => _etat == EtatSeance.enPause ? _partir(_arret) : const [];

  /// Refusé pendant une prise : une prise se joue d'une traite.
  bool changerVitesse(Vitesse vitesse) {
    if (demande.auTempo && _etat == EtatSeance.enCours) return false;
    _vitesse = vitesse;
    if (_etat == EtatSeance.enCours) {
      _temps = _temps.auTempo(vitesse.de(_tempoMorceau), _horloge.maintenant);
    }
    return true;
  }
}
