import 'package:meta/meta.dart';
import 'package:tok_application/tok_application.dart';
import 'package:tok_domain/tok_domain.dart';

sealed class PieceState {
  const PieceState();
}

final class NoPiece extends PieceState {
  const NoPiece({this.notFound = false});
  final bool notFound;
}

/// A piece is open: [phase] says what we are doing with it.
@immutable
final class LoadedPiece extends PieceState {
  const LoadedPiece({
    required this.desk,
    required this.number,
    required this.hands,
    required this.speed,
    this.phase = const AtBook(),
    this.message,
    this.guided = false,
  });

  final Desk desk;

  /// The number of the open passage.
  final int number;
  final PlayedHands hands;
  final Speed speed;
  final Phase phase;

  /// Why the last request did not work.
  final String? message;

  /// "Guide me" chooses what comes next.
  final bool guided;

  Piece get piece => desk.piece;
  Passage get passage => piece.passages[number - 1];

  /// The measure to check before this passage can be engraved.
  Doubt? get doubt => desk.open.checkup.holds(passage);

  LoadedPiece copy({
    Desk? desk,
    int? number,
    PlayedHands? hands,
    Speed? speed,
    Phase? phase,
    String? message,
    bool? guided,
  }) => LoadedPiece(
    desk: desk ?? this.desk,
    number: number ?? this.number,
    hands: hands ?? this.hands,
    speed: speed ?? this.speed,
    phase: phase ?? this.phase,
    message: message,
    guided: guided ?? this.guided,
  );

  /// The page next door, or this one at either end of the book.
  LoadedPiece turned(int direction) =>
      copy(number: (number + direction).clamp(1, piece.passages.length));

  /// After an engraved take, the book at the next passage to work on.
  LoadedPiece get atNextPassage => copy(
    phase: const AtBook(),
    number: number == piece.passages.length ? desk.disc.next : number + 1,
  );

  /// [measure] needs checking, for the hand being played.
  LoadedPiece reported(int measure) {
    final hand = switch (phase) {
      Playing(current: [final note, ...]) => note.hand,
      _ => Hand.right,
    };
    final open = desk.open;
    return copy(desk: Desk(open.withCheckup(open.checkup.report(measure, hand)), desk.disc));
  }
}

sealed class Phase {
  const Phase();

  /// What is being played, or has just been played.
  Mode? get mode => null;
}

final class AtBook extends Phase {
  const AtBook();
}

/// Listening, learning and taking: only the mode changes.
@immutable
final class Playing extends Phase {
  const Playing({
    required this.mode,
    this.played = const {},
    this.missed = const {},
    this.current = const [],
    this.wrong = const {},
    this.tok = const {},
    this.index,
    this.countIn,
    this.finished = false,
    this.from,
  });

  @override
  final Mode mode;
  final Set<NoteId> played;
  final Set<NoteId> missed;

  /// The notes to play now, or the ones heard while listening.
  final List<Note> current;

  /// The striped keys: the user has just made a mistake.
  final Set<Pitch> wrong;

  /// The keys Tok presses.
  final Set<Pitch> tok;

  /// The notes to look for after a mistake.
  final List<Pitch>? index;
  final int? countIn;

  /// A finished listening stays on screen.
  final bool finished;

  /// Straight through: the number of the passage the music left from. Otherwise `null`.
  final int? from;

  Playing copy({
    Set<NoteId>? played,
    Set<NoteId>? missed,
    List<Note>? current,
    Set<Pitch>? wrong,
    Set<Pitch>? tok,
    List<Pitch>? Function()? index,
    int? Function()? countIn,
    bool? finished,
  }) => Playing(
    mode: mode,
    played: played ?? this.played,
    missed: missed ?? this.missed,
    current: current ?? this.current,
    wrong: wrong ?? this.wrong,
    tok: tok ?? this.tok,
    index: index == null ? this.index : index(),
    countIn: countIn == null ? this.countIn : countIn(),
    finished: finished ?? this.finished,
    from: from,
  );
}

final class Paused extends Phase {
  const Paused({required this.game, required this.measure, this.unplugged = false});

  /// What we will find again when resuming.
  final Playing game;
  final int measure;

  /// The keyboard left while playing.
  final bool unplugged;

  @override
  Mode get mode => game.mode;

  Paused get pluggedBack => Paused(game: game, measure: measure);
}

/// The end of a "learn", or of a take that was not enough.
final class AtSummary extends Phase {
  const AtSummary({required this.mode, required this.result});
  @override
  final Mode mode;
  final Result result;
}

final class EngravedTake extends Phase {
  const EngravedTake({required this.take, this.best});
  final Take take;

  /// The former take, kept because it was better.
  final Take? best;
}

final class AllEngraved extends Phase {
  const AllEngraved();
}
