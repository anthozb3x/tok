import 'package:meta/meta.dart';
import 'package:tok_domain/tok_domain.dart';

/// Où en est l'ajout d'un morceau.
@immutable
sealed class ImportState {
  const ImportState();

  /// Un mot pour le répertoire quand l'import vit sa vie en fond.
  String? get news => null;
}

final class FileChoice extends ImportState {
  const FileChoice();
}

/// Ce fichier est déjà dans le répertoire.
final class AlreadyThere extends ImportState {
  const AlreadyThere(this.file, this.card);
  final String file;
  final PieceCard card;
}

final class ReadingInProgress extends ImportState {
  const ReadingInProgress({this.stageProgress});
  final StageProgress? stageProgress;

  /// Lire un fichier est presque instantané, reconnaître des photos est long.
  double get progress => switch (stageProgress) {
    (stage: 'photo', :final done, :final total) when total > 0 => 0.9 * done / total,
    (stage: 'dessin', :final done, :final total) when total > 0 => 0.1 + 0.9 * done / total,
    null => 0,
    _ => 0.1,
  };

  @override
  String get news => 'Je lis ton morceau, ${(progress * 100).round()} %';
}

final class PieceReady extends ImportState {
  const PieceReady(this.card, {required this.title, required this.composer});
  final PieceCard card;
  final String title;
  final String composer;

  PieceReady copy({String? title, String? composer}) =>
      PieceReady(card, title: title ?? this.title, composer: composer ?? this.composer);

  @override
  String get news => 'Ton morceau est prêt';
}

final class ImportFailed extends ImportState {
  const ImportFailed(this.failure);
  final ImportFailure failure;

  @override
  String get news => 'L’import a raté';
}
