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

  /// The rank of its measure, from 1.
  final int measure;
  final Beat start;

  /// The written duration, ties included.
  final Beat duration;

  /// How long it sounds: more than [duration] with the pedal.
  final Beat resonance;

  /// A grace note: played if wanted, never required.
  final bool grace;

  /// The notes the tie absorbed, to color with it.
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

  /// Its rank in the piece, from 1.
  final int number;
  final Beat start;

  /// Its real length: a pickup is shorter than its time signature.
  final Beat duration;

  /// The time signature: [beats] times a note of [unit].
  final int beats;
  final int unit;

  Beat get end => start + duration;
  Beat get oneBeat => Beat(4 / unit);
  Beat get expectedDuration => Beat(beats * 4 / unit);
}

/// Four measures, the unit of work.
@immutable
class Passage {
  const Passage({required this.number, required this.measures});

  static const length = 4;

  /// From 1.
  final int number;
  final List<Measure> measures;

  int get first => measures.first.number;
  int get last => measures.last.number;
  Beat get start => measures.first.start;
  Beat get end => measures.last.end;

  /// The measure played at this position, in quarter notes. During a count-in, the first one.
  Measure measureAt(double position) => measures.lastWhere(
    (m) => m.start.value <= position + Beat.noGap,
    orElse: () => measures.first,
  );

  bool contains(Note note) => note.measure >= first && note.measure <= last;
}

/// An imported score.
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
    if (notes.isEmpty || measures.isEmpty) throw ArgumentError('A piece has at least one note');
  }

  final String title;
  final String composer;
  final Tempo tempo;
  final List<Measure> measures;

  /// In playing order, from the lowest to the highest.
  final List<Note> notes;
  final List<Passage> passages;

  Set<Hand> get hands => {for (final n in notes) n.hand};

  List<Note> notesOf(Passage passage) => [
    for (final n in notes)
      if (passage.contains(n)) n,
  ];

  /// The passage played at this position, in quarter notes.
  Passage passageAt(double position) => passages.lastWhere(
    (p) => p.start.value <= position + Beat.noGap,
    orElse: () => passages.first,
  );

  /// The numbers of the passages whose notes are not the same in [other]. Where a passage starts
  /// does not matter: changing one measure shifts all that follow.
  Set<int> passagesUnlike(Piece other) => {
    for (final (rank, passage) in passages.indexed)
      if (!_alike(passage, other, other.passages.elementAtOrNull(rank))) passage.number,
  };

  bool _alike(Passage mine, Piece other, Passage? theirs) {
    if (theirs == null) return false;
    final (notes, others) = (notesOf(mine), other.notesOf(theirs));
    if (notes.length != others.length) return false;
    for (final (rank, a) in notes.indexed) {
      final b = others[rank];
      if (a.id != b.id || a.pitch != b.pitch || a.hand != b.hand) return false;
      if (!(a.start - mine.start).equal(b.start - theirs.start)) return false;
      if (!a.duration.equal(b.duration)) return false;
    }
    return true;
  }

  static List<Passage> _split(List<Measure> measures) => List.unmodifiable([
    for (var i = 0; i < measures.length; i += Passage.length)
      Passage(
        number: i ~/ Passage.length + 1,
        measures: List.unmodifiable(measures.skip(i).take(Passage.length)),
      ),
  ]);
}
