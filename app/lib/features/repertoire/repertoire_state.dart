import 'package:meta/meta.dart';
import 'package:tok_domain/tok_domain.dart' hide Gesture;

/// Ce qu'on fait au morceau choisi.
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

  /// `null` pendant la première lecture.
  final List<Shelving>? pieces;
  final int chosen;
  final Gesture gesture;

  /// Ce que l'utilisateur écrit pendant qu'il renomme.
  final String title;
  final String composer;

  /// Un fichier de progression illisible a été mis de côté.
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
