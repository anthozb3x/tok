import 'package:meta/meta.dart';

import '../sheet/piece.dart';
import '../sheet/values.dart';
import 'play_values.dart';

/// What happens during a session.
@immutable
sealed class GameEvent {
  const GameEvent();
}

/// Tok plays a note: the other hand, or the whole passage while listening.
final class TokPlayed extends GameEvent {
  const TokPlayed(this.note);
  final Note note;
}

final class TokReleased extends GameEvent {
  const TokReleased(this.note);
  final Note note;
}

/// A beat goes by. [countIn] is 1, 2, 3… before the start, then `null`.
final class MetronomeBeat extends GameEvent {
  const MetronomeBeat({required this.first, this.countIn});
  final bool first;
  final int? countIn;
}

final class NoteCorrect extends GameEvent {
  const NoteCorrect(this.note);
  final Note note;
}

/// All the notes of a step are played.
final class StepDone extends GameEvent {
  const StepDone(this.steps);
  final NoteStep steps;
}

/// One key too many, and the notes to look for.
final class NoteWrong extends GameEvent {
  const NoteWrong(this.pitch, this.expected);
  final Pitch pitch;
  final List<Pitch> expected;
}

final class NoteMissed extends GameEvent {
  const NoteMissed(this.note);
  final Note note;
}

final class SessionFinished extends GameEvent {
  const SessionFinished(this.result);

  /// `null` while listening.
  final Result? result;
}

final class PassageEngraved extends GameEvent {
  const PassageEngraved(this.take);
  final Take take;
}

/// The summary of a session.
@immutable
class Result {
  const Result({
    required this.score,
    required this.notes,
    required this.missed,
    required this.mistakes,
  });

  final Score score;

  /// All the notes asked for.
  final List<Note> notes;
  final List<Note> missed;
  final int mistakes;

  int get correct => notes.length - missed.length;
  int get correctToEngrave => Score.correctToEngrave(mistakes: mistakes, notes: notes.length);

  /// The measure missing the most notes, the first one in case of a tie.
  int? get stuckMeasure {
    final byMeasure = <int, int>{};
    for (final n in missed) {
      byMeasure.update(n.measure, (v) => v + 1, ifAbsent: () => 1);
    }
    if (byMeasure.isEmpty) return null;
    return byMeasure.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }
}

/// A successful take, engraved on the disc.
@immutable
class Take {
  const Take({
    required this.passage,
    required this.score,
    required this.hands,
    required this.speed,
    required this.velocities,
  });

  /// The number of the passage.
  final int passage;
  final Score score;
  final PlayedHands hands;
  final Speed speed;

  /// The force of every note asked for, 0 if it is missed. This is the groove.
  final List<Force> velocities;
}
