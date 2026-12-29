import 'package:meta/meta.dart';

import 'values.dart';

@immutable
class Note {
  const Note({
    required this.id,
    required this.pitch,
    required this.hand,
    required this.measure,
    required this.start,
    required this.duration,
    Beat? resonance,
    this.grace = false,
    this.tied = const [],
  }) : resonance = resonance ?? duration;

  final NoteId id;
  final Pitch pitch;
  final Hand hand;

  /// Le rang de sa mesure, à partir de 1.
  final int measure;
  final Beat start;

  /// La durée écrite, liaisons comprises.
  final Beat duration;

  /// Combien de temps elle sonne : plus que [duree] avec la pédale.
  final Beat resonance;

  /// Une petite note : jouée si on veut, jamais exigée.
  final bool grace;

  /// Les notes que la liaison a absorbées, à colorer avec elle.
  final List<NoteId> tied;

  Beat get end => start + duration;

  Note copy({Beat? duration, Beat? resonance, List<NoteId>? tied}) => Note(
    id: id,
    pitch: pitch,
    hand: hand,
    measure: measure,
    start: start,
    duration: duration ?? this.duration,
    resonance: resonance ?? (duration == null ? this.resonance : null),
    grace: grace,
    tied: tied ?? this.tied,
  );
}

@immutable
class Measure {
  const Measure({
    required this.number,
    required this.start,
    required this.duration,
    this.beats = 4,
    this.unit = 4,
  });

  /// Son rang dans le morceau, à partir de 1.
  final int number;
  final Beat start;

  /// Sa vraie longueur : une levée est plus courte que son chiffrage.
  final Beat duration;

  /// Le chiffrage : [temps] fois une note d'[unite].
  final int beats;
  final int unit;

  Beat get end => start + duration;
  Beat get oneBeat => Beat(4 / unit);
  Beat get expectedDuration => Beat(beats * 4 / unit);
}

/// Quatre mesures, l'unité de travail.
@immutable
class Passage {
  const Passage({required this.number, required this.measures});

  static const length = 4;

  /// À partir de 1.
  final int number;
  final List<Measure> measures;

  int get first => measures.first.number;
  int get last => measures.last.number;
  Beat get start => measures.first.start;
  Beat get end => measures.last.end;

  /// La mesure jouée à cette position, en noires. Pendant un décompte, c'est la première.
  Measure measureAt(double position) => measures.lastWhere(
    (m) => m.start.value <= position + Beat.noGap,
    orElse: () => measures.first,
  );

  bool contains(Note note) => note.measure >= first && note.measure <= last;
}

/// Une partition importée.
@immutable
class Piece {
  Piece({
    required this.title,
    required this.composer,
    required this.tempo,
    required List<Measure> measures,
    required List<Note> notes,
  }) : measures = List.unmodifiable(measures),
       notes = List.unmodifiable(notes),
       passages = _split(measures) {
    if (notes.isEmpty || measures.isEmpty) throw ArgumentError('Un morceau a au moins une note');
  }

  final String title;
  final String composer;
  final Tempo tempo;
  final List<Measure> measures;

  /// Dans l'ordre où on les joue, de la plus grave à la plus aiguë.
  final List<Note> notes;
  final List<Passage> passages;

  Set<Hand> get hands => {for (final n in notes) n.hand};

  List<Note> notesOf(Passage passage) => [
    for (final n in notes)
      if (passage.contains(n)) n,
  ];

  static List<Passage> _split(List<Measure> measures) => List.unmodifiable([
    for (var i = 0; i < measures.length; i += Passage.length)
      Passage(
        number: i ~/ Passage.length + 1,
        measures: List.unmodifiable(measures.skip(i).take(Passage.length)),
      ),
  ]);
}
