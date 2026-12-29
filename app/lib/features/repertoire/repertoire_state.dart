import 'package:meta/meta.dart';
import 'package:tok_domain/tok_domain.dart' hide Gesture;

/// What is being done to the chosen piece.
enum Gesture { browse, rename, delete }

@immutable
class RepertoireState {
  const RepertoireState({
    this.pieces,
    this.chosen = 0,
    this.gesture = Gesture.browse,
    this.title = '',
    this.composer = '',
    this.damaged = false,
  });

  /// `null` during the first read.
  final List<Shelving>? pieces;
  final int chosen;
  final Gesture gesture;

  /// What the user types while renaming.
  final String title;
  final String composer;

  /// An unreadable progress file was set aside.
  final bool damaged;

  Shelving? get current => pieces?.elementAtOrNull(chosen);

  RepertoireState copy({
    List<Shelving>? pieces,
    int? chosen,
    Gesture? gesture,
    String? title,
    String? composer,
  }) => RepertoireState(
    pieces: pieces ?? this.pieces,
    chosen: chosen ?? this.chosen,
    gesture: gesture ?? this.gesture,
    title: title ?? this.title,
    composer: composer ?? this.composer,
    damaged: damaged,
  );
}
