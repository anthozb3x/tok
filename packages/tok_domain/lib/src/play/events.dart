import 'package:meta/meta.dart';

import '../sheet/piece.dart';
import '../sheet/values.dart';
import 'play_values.dart';

/// Ce qui se passe pendant une séance.
@immutable
sealed class GameEvent {
  const GameEvent();
}

/// Tok joue une note : l'autre main, ou tout le passage en écoute.
final class TokPlayed extends GameEvent {
  const TokPlayed(this.note);
  final Note note;
}

final class TokReleased extends GameEvent {
  const TokReleased(this.note);
  final Note note;
}

/// Un temps passe. [decompte] vaut 1, 2, 3… avant le départ, puis `null`.
final class MetronomeBeat extends GameEvent {
  const MetronomeBeat({required this.first, this.countIn});
  final bool first;
  final int? countIn;
}

final class NoteCorrect extends GameEvent {
  const NoteCorrect(this.note);
  final Note note;
}

/// Toutes les notes d'un pas sont jouées.
final class StepDone extends GameEvent {
  const StepDone(this.steps);
  final NoteStep steps;
}

/// Une touche de trop, et les notes qu'il fallait chercher.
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

  /// `null` en écoute.
  final Result? result;
}

final class PassageEngraved extends GameEvent {
  const PassageEngraved(this.take);
  final Take take;
}

/// Le bilan d'une séance.
@immutable
class Result {
  const Result({
    required this.score,
    required this.notes,
    required this.missed,
    required this.mistakes,
  });

  final Score score;

  /// Toutes les notes demandées.
  final List<Note> notes;
  final List<Note> missed;
  final int mistakes;

  int get correct => notes.length - missed.length;
  int get correctToEngrave => Score.correctToEngrave(mistakes: mistakes, notes: notes.length);

  /// La mesure où il manque le plus de notes, la première en cas d'égalité.
  int? get stuckMeasure {
    final byMeasure = <int, int>{};
    for (final n in missed) {
      byMeasure.update(n.measure, (v) => v + 1, ifAbsent: () => 1);
    }
    if (byMeasure.isEmpty) return null;
    return byMeasure.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }
}

/// Une prise réussie, gravée sur le disque.
@immutable
class Take {
  const Take({
    required this.passage,
    required this.score,
    required this.hands,
    required this.speed,
    required this.velocities,
  });

  /// Le numéro du passage.
  final int passage;
  final Score score;
  final PlayedHands hands;
  final Speed speed;

  /// La force de chaque note demandée, 0 si elle est ratée. C'est le sillon.
  final List<Force> velocities;
}
