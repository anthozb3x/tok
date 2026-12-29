import 'package:meta/meta.dart';

import 'valeurs.dart';

@immutable
class Note {
  const Note({
    required this.id,
    required this.hauteur,
    required this.main,
    required this.mesure,
    required this.debut,
    required this.duree,
    Beat? resonance,
    this.petite = false,
    this.liees = const [],
  }) : resonance = resonance ?? duree;

  final IdNote id;
  final Hauteur hauteur;
  final Main main;

  /// Le rang de sa mesure, à partir de 1.
  final int mesure;
  final Beat debut;

  /// La durée écrite, liaisons comprises.
  final Beat duree;

  /// Combien de temps elle sonne : plus que [duree] avec la pédale.
  final Beat resonance;

  /// Une petite note : jouée si on veut, jamais exigée.
  final bool petite;

  /// Les notes que la liaison a absorbées, à colorer avec elle.
  final List<IdNote> liees;

  Beat get fin => debut + duree;

  Note copie({Beat? duree, Beat? resonance, List<IdNote>? liees}) => Note(
    id: id,
    hauteur: hauteur,
    main: main,
    mesure: mesure,
    debut: debut,
    duree: duree ?? this.duree,
    resonance: resonance ?? (duree == null ? this.resonance : null),
    petite: petite,
    liees: liees ?? this.liees,
  );
}

@immutable
class Mesure {
  const Mesure({
    required this.numero,
    required this.debut,
    required this.duree,
    this.temps = 4,
    this.unite = 4,
  });

  /// Son rang dans le morceau, à partir de 1.
  final int numero;
  final Beat debut;

  /// Sa vraie longueur : une levée est plus courte que son chiffrage.
  final Beat duree;

  /// Le chiffrage : [temps] fois une note d'[unite].
  final int temps;
  final int unite;

  Beat get fin => debut + duree;
  Beat get unTemps => Beat(4 / unite);
  Beat get dureeAttendue => Beat(temps * 4 / unite);
}

/// Quatre mesures, l'unité de travail.
@immutable
class Passage {
  const Passage({required this.numero, required this.mesures});

  static const longueur = 4;

  /// À partir de 1.
  final int numero;
  final List<Mesure> mesures;

  int get premiere => mesures.first.numero;
  int get derniere => mesures.last.numero;
  Beat get debut => mesures.first.debut;
  Beat get fin => mesures.last.fin;

  /// La mesure jouée à cette position, en noires. Pendant un décompte, c'est la première.
  Mesure mesureA(double position) => mesures.lastWhere(
    (m) => m.debut.valeur <= position + Beat.ecartNul,
    orElse: () => mesures.first,
  );

  bool contient(Note note) => note.mesure >= premiere && note.mesure <= derniere;
}

/// Une partition importée.
@immutable
class Morceau {
  Morceau({
    required this.titre,
    required this.compositeur,
    required this.tempo,
    required List<Mesure> mesures,
    required List<Note> notes,
  }) : mesures = List.unmodifiable(mesures),
       notes = List.unmodifiable(notes),
       passages = _decouper(mesures) {
    if (notes.isEmpty || mesures.isEmpty) throw ArgumentError('Un morceau a au moins une note');
  }

  final String titre;
  final String compositeur;
  final Tempo tempo;
  final List<Mesure> mesures;

  /// Dans l'ordre où on les joue, de la plus grave à la plus aiguë.
  final List<Note> notes;
  final List<Passage> passages;

  Set<Main> get mains => {for (final n in notes) n.main};

  List<Note> notesDe(Passage passage) => [
    for (final n in notes)
      if (passage.contient(n)) n,
  ];

  static List<Passage> _decouper(List<Mesure> mesures) => List.unmodifiable([
    for (var i = 0; i < mesures.length; i += Passage.longueur)
      Passage(
        numero: i ~/ Passage.longueur + 1,
        mesures: List.unmodifiable(mesures.skip(i).take(Passage.longueur)),
      ),
  ]);
}
