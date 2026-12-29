import '../partition/morceau.dart';
import '../partition/valeurs.dart';
import 'evenements.dart';
import 'ligne_de_temps.dart';
import 'valeurs_jeu.dart';

/// Dit si ce que joue l'utilisateur est juste.
abstract interface class Juge {
  List<EvenementJeu> jouer(Hauteur hauteur, Force force, Duration maintenant);

  /// Ce que le temps qui passe décide.
  List<EvenementJeu> avancer(Duration maintenant);
  bool get fini;
  Resultat get resultat;
  List<Force> get intensites;
}

/// Apprendre : le morceau attend la bonne note.
class JugeApprendre implements Juge {
  JugeApprendre(List<Note> notes, {this.enPrise = false})
    : pas = Pas.grouper(notes),
      _petites = [
        for (final n in notes)
          if (n.petite) n,
      ];

  /// Rejouer le pas d'avant juste après l'avoir réussi n'est pas une erreur.
  static const tolerance = Duration(milliseconds: 120);

  /// Une prise qui attend : une note n'est juste que si on la trouve sans se tromper.
  final bool enPrise;

  final List<Pas> pas;
  final List<Note> _petites;
  final _jouees = <IdNote, Force>{};
  final _cherchees = <IdNote>{};
  int _rang = 0;
  int _erreurs = 0;
  Duration? _dernierPas;

  int get rang => _rang;
  Pas? get attendu => fini ? null : pas[_rang];

  @override
  bool get fini => _rang >= pas.length;

  @override
  List<EvenementJeu> avancer(Duration maintenant) => const [];

  @override
  List<EvenementJeu> jouer(Hauteur hauteur, Force force, Duration maintenant) {
    final attendu = this.attendu;
    if (attendu == null) return const [];
    final note = attendu.notes.where((n) => n.hauteur == hauteur).firstOrNull;
    if (note == null) return _horsDuPas(hauteur, attendu, maintenant);
    if (_jouees.containsKey(note.id)) return const [];
    _jouees[note.id] = force;
    if (!attendu.notes.every((n) => _jouees.containsKey(n.id))) return [NoteJuste(note)];
    _rang++;
    _dernierPas = maintenant;
    return [NoteJuste(note), PasReussi(attendu)];
  }

  List<EvenementJeu> _horsDuPas(Hauteur hauteur, Pas attendu, Duration maintenant) {
    if (_rejoue(hauteur, maintenant) || _petiteNote(hauteur)) return const [];
    _erreurs++;
    final reste = [
      for (final n in attendu.notes)
        if (!_jouees.containsKey(n.id)) n,
    ];
    _cherchees.addAll(reste.map((n) => n.id));
    return [
      NoteFausse(hauteur, [for (final n in reste) n.hauteur]),
    ];
  }

  bool _rejoue(Hauteur hauteur, Duration maintenant) {
    final depuis = _dernierPas;
    return depuis != null &&
        maintenant - depuis < tolerance &&
        pas[_rang - 1].notes.any((n) => n.hauteur == hauteur);
  }

  /// Entre le pas d'avant et le pas d'après, une petite note est à sa place.
  bool _petiteNote(Hauteur hauteur) {
    final avant = _rang == 0 ? Beat.zero : pas[_rang - 1].debut;
    final apres = _rang + 1 < pas.length ? pas[_rang + 1].debut : null;
    return _petites.any(
      (n) => n.hauteur == hauteur && n.debut >= avant && (apres == null || n.debut <= apres),
    );
  }

  List<Note> get _notes => [for (final p in pas) ...p.notes];

  @override
  Resultat get resultat {
    final notes = _notes;
    if (enPrise) {
      final ratees = notes.where((n) => _cherchees.contains(n.id)).toList();
      return Resultat(
        score: Score.prise(justes: notes.length - ratees.length, erreurs: 0, notes: notes.length),
        notes: notes,
        ratees: ratees,
        erreurs: 0,
      );
    }
    return Resultat(
      score: Score.apprendre(notes: notes.length, erreurs: _erreurs),
      notes: notes,
      ratees: const [],
      erreurs: _erreurs,
    );
  }

  @override
  List<Force> get intensites => [
    for (final n in _notes)
      enPrise && _cherchees.contains(n.id) ? Force(0) : _jouees[n.id] ?? Force(0),
  ];
}

/// Prise au tempo : chaque note se joue à son heure.
class JugePrise implements Juge {
  JugePrise(List<Note> notes, this._temps)
    : _notes = [
        for (final n in notes)
          if (!n.petite) n,
      ],
      _petites = [
        for (final n in notes)
          if (n.petite) n,
      ];

  /// De part et d'autre de l'heure exacte, quel que soit le tempo.
  static const fenetre = Duration(milliseconds: 240);

  final LigneDeTemps _temps;
  final List<Note> _notes;
  final List<Note> _petites;
  final _justes = <IdNote, Force>{};
  final _ratees = <IdNote>{};
  int _erreurs = 0;

  Duration _ecart(Note n, Duration maintenant) =>
      (maintenant - _temps.heureDe(n.debut.valeur)).abs();

  bool _ouverte(Note n) => !_justes.containsKey(n.id) && !_ratees.contains(n.id);

  @override
  List<EvenementJeu> jouer(Hauteur hauteur, Force force, Duration maintenant) {
    // Avant le départ, on peut se chauffer les doigts.
    if (maintenant + fenetre < _temps.heureDe(_notes.first.debut.valeur)) return const [];
    Note? proche;
    for (final n in _notes) {
      if (n.hauteur != hauteur || !_ouverte(n) || _ecart(n, maintenant) >= fenetre) continue;
      if (proche == null || _ecart(n, maintenant) < _ecart(proche, maintenant)) proche = n;
    }
    if (proche != null) {
      _justes[proche.id] = force;
      return [NoteJuste(proche)];
    }
    if (_petites.any((n) => n.hauteur == hauteur && _ecart(n, maintenant) < fenetre)) {
      return const [];
    }
    _erreurs++;
    return [
      NoteFausse(hauteur, [
        for (final n in _notes)
          if (_ouverte(n) && _ecart(n, maintenant) < fenetre) n.hauteur,
      ]),
    ];
  }

  @override
  List<EvenementJeu> avancer(Duration maintenant) => [
    for (final n in _notes)
      if (_ouverte(n) && maintenant >= _temps.heureDe(n.debut.valeur) + fenetre) _rater(n),
  ];

  NoteRatee _rater(Note n) {
    _ratees.add(n.id);
    return NoteRatee(n);
  }

  @override
  bool get fini => !_notes.any(_ouverte);

  @override
  Resultat get resultat => Resultat(
    score: Score.prise(justes: _justes.length, erreurs: _erreurs, notes: _notes.length),
    notes: _notes,
    ratees: [
      for (final n in _notes)
        if (!_justes.containsKey(n.id)) n,
    ],
    erreurs: _erreurs,
  );

  @override
  List<Force> get intensites => [for (final n in _notes) _justes[n.id] ?? Force(0)];
}
