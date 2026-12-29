import 'package:meta/meta.dart';

import '../sheet/piece.dart';
import '../sheet/values.dart';

/// The time, given from outside: the engine never reads the system's.
abstract interface class Clock {
  Duration get now;
}

enum Mode { listen, learn, take }

/// The hands the user works on. Tok plays the other.
enum PlayedHands {
  right('Right hand'),
  left('Left hand'),
  both('Both hands');

  const PlayedHands(this.text);
  final String text;

  /// The right hand first, if it plays.
  static PlayedHands toBegin(Set<Hand> hands) => hands.contains(Hand.right) ? right : left;

  bool includes(Hand hand) => this == both || name == hand.name;

  PlayedHands get next => values[(index + 1) % values.length];
}

/// The tempo, as a percentage of the piece's: from 40 to 120, in steps of 10.
extension type const Speed._(int percent) {
  factory Speed(int percent) {
    if (percent < min || percent > max || percent % steps != 0) {
      throw ArgumentError.value(percent, 'speed');
    }
    return Speed._(percent);
  }

  static const min = 40;
  static const max = 120;
  static const steps = 10;
  static const initial = Speed._(70);

  /// After the fastest, back to the slowest.
  Speed get next => Speed._(percent >= max ? min : percent + steps);

  Tempo of(Tempo tempo) => tempo.times(percent / 100);
}

/// The force of a key, from 0 to 1.
extension type const Force._(double value) {
  factory Force(double value) => Force._(value.isNaN ? 0 : value.clamp(0, 1).toDouble());

  static const average = Force._(0.6);
  static const soft = Force._(0.45);
}

/// As a percentage.
extension type const Score._(int value) {
  factory Score(int value) =>
      value < 0 || value > 100 ? throw RangeError.range(value, 0, 100, 'score') : Score._(value);

  /// Learning: every mistake weighs as much as a note.
  factory Score.learn({required int notes, required int mistakes}) =>
      Score((100 * notes / (notes + mistakes)).round());

  /// Take: a mistake costs half a note.
  factory Score.take({required int correct, required int mistakes, required int notes}) {
    final raw = (100 * (correct - 0.5 * mistakes) / notes).round();
    return Score(raw < 0 ? 0 : raw);
  }

  static const toEngrave = 80;

  /// Enough to engrave the passage.
  bool get engraves => value >= toEngrave;

  /// The number of correct notes needed to engrave.
  static int correctToEngrave({required int mistakes, required int notes}) {
    var correct = 0;
    while (correct < notes &&
        !Score.take(correct: correct, mistakes: mistakes, notes: notes).engraves) {
      correct++;
    }
    return correct;
  }
}

/// The notes to play at the same time.
@immutable
class NoteStep {
  const NoteStep(this.notes);

  /// In quarter notes: below that, two notes start together.
  static const gap = 0.02;

  final List<Note> notes;

  Beat get start => notes.first.start;

  /// [notes] is in time order. Grace notes are never required.
  static List<NoteStep> group(Iterable<Note> notes) {
    final groups = <List<Note>>[];
    for (final n in notes.where((n) => !n.grace)) {
      final using = groups.lastOrNull;
      if (using != null && n.start.value - using.first.start.value < gap) {
        using.add(n);
      } else {
        groups.add([n]);
      }
    }
    return [for (final g in groups) NoteStep(List.unmodifiable(g))];
  }
}
