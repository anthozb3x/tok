import 'package:meta/meta.dart';
import 'package:tok_design/translation.dart';
import 'package:tok_domain/tok_domain.dart';

/// Where adding a piece stands.
@immutable
sealed class ImportState {
  const ImportState();

  /// A word for the repertoire while the import lives in the background.
  String? get news => null;
}

final class FileChoice extends ImportState {
  const FileChoice();
}

/// This file is already in the repertoire.
final class AlreadyThere extends ImportState {
  const AlreadyThere(this.file, this.card);
  final String file;
  final PieceCard card;
}

final class ReadingInProgress extends ImportState {
  const ReadingInProgress({this.stageProgress});
  final StageProgress? stageProgress;

  /// Reading a file is almost instant, recognizing photos takes long.
  double get progress => switch (stageProgress) {
    (stage: 'photo', :final done, :final total) when total > 0 => 0.9 * done / total,
    (stage: 'dessin', :final done, :final total) when total > 0 => 0.1 + 0.9 * done / total,
    null => 0,
    _ => 0.1,
  };

  @override
  String get news => tr('Reading your piece, {0}%', [(progress * 100).round()]);
}

final class PieceReady extends ImportState {
  const PieceReady(this.card, {required this.title, required this.composer});
  final PieceCard card;
  final String title;
  final String composer;

  PieceReady copy({String? title, String? composer}) =>
      PieceReady(card, title: title ?? this.title, composer: composer ?? this.composer);

  @override
  String get news => tr('Your piece is ready');
}

final class ImportFailed extends ImportState {
  const ImportFailed(this.failure);
  final ImportFailure failure;

  @override
  String get news => tr('The import failed');
}
