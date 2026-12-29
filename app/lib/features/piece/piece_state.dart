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

/// Un morceau est ouvert : [phase] dit ce qu'on y fait.
@immutable
final class LoadedPiece extends PieceState {
  const LoadedPiece({
    required this.desk,
    required this.number,
    required this.hands,
    required this.speed,
    this.phase = const AtBook(),
    this.message,
  });

  final Desk desk;

  /// Le numéro du passage ouvert.
  final int number;
  final PlayedHands hands;
  final Speed speed;
  final Phase phase;

  /// Pourquoi la dernière demande n'a pas marché.
  final String? message;

  Piece get piece => desk.piece;
  Passage get passage => piece.passages[number - 1];

  /// La mesure à vérifier avant de pouvoir graver ce passage.
  Doubt? get doubt => desk.open.checkup.holds(passage);

  LoadedPiece copy({
    Desk? desk,
    int? number,
    PlayedHands? hands,
    Speed? speed,
    Phase? phase,
    String? message,
  }) => LoadedPiece(
    desk: desk ?? this.desk,
    number: number ?? this.number,
    hands: hands ?? this.hands,
    speed: speed ?? this.speed,
    phase: phase ?? this.phase,
    message: message,
  );
}

sealed class Phase {
  const Phase();

  /// Ce qu'on joue, ou qu'on vient de jouer.
  Mode? get mode => null;
}

final class AtBook extends Phase {
  const AtBook();
}

/// Écouter, apprendre et prise : seul le mode change.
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
  });

  @override
  final Mode mode;
  final Set<NoteId> played;
  final Set<NoteId> missed;

  /// Les notes à jouer maintenant, ou celles qu'on entend en écoute.
  final List<Note> current;

  /// Les touches rayées : l'utilisateur vient de se tromper.
  final Set<Pitch> wrong;

  /// Les touches que Tok enfonce.
  final Set<Pitch> tok;

  /// Les notes à chercher après une erreur.
  final List<Pitch>? index;
  final int? countIn;

  /// Une écoute terminée reste à l'écran.
  final bool finished;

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
  );
}

final class Paused extends Phase {
  const Paused({required this.game, required this.measure, this.unplugged = false});

  /// Ce qu'on retrouvera en reprenant.
  final Playing game;
  final int measure;

  /// Le clavier est parti pendant le jeu.
  final bool unplugged;

  @override
  Mode get mode => game.mode;

  Paused get pluggedBack => Paused(game: game, measure: measure);
}

/// La fin d'un « apprendre », ou d'une prise qui n'a pas suffi.
final class AtSummary extends Phase {
  const AtSummary({required this.mode, required this.result});
  @override
  final Mode mode;
  final Result result;
}

final class EngravedTake extends Phase {
  const EngravedTake({required this.take, this.best});
  final Take take;

  /// L'ancienne prise, gardée parce qu'elle était meilleure.
  final Take? best;
}

final class AllEngraved extends Phase {
  const AllEngraved();
}
