import 'package:tok_domain/tok_domain.dart';

/// Writes a correction, or undoes it. The takes of the other passages stay.
class CorrectMeasure {
  const CorrectMeasure(this._pieces, this._progress);
  final PieceRepository _pieces;
  final ProgressRepository _progress;

  Future<ImportFailure?> call(OpenedPiece open, Draft draft) async {
    final failure = await _pieces.correct(
      open.id,
      measure: draft.measure,
      gestures: draft.gestures,
    );
    if (failure == null) {
      final measure = draft.measure;
      final corrected = open.piece.passages.where((p) => measure >= p.first && measure <= p.last);
      await _eraseTakes(open, {for (final p in corrected) p.number});
    }
    return failure;
  }

  Future<ImportFailure?> cancel(OpenedPiece open) async {
    final failure = await _pieces.undoCorrection(open.id);
    if (failure != null) return failure;
    final restored = await _pieces.open(open.id);
    if (restored != null) await _eraseTakes(open, open.piece.passagesUnlike(restored.piece));
    return null;
  }

  /// The takes of these passages no longer match their notes.
  Future<void> _eraseTakes(OpenedPiece open, Set<int> changed) async {
    final passages = open.piece.passages.length;
    final disc = await _progress.read(open.id, passages: passages);
    if (!changed.any((p) => disc.take(p) != null)) return;
    await _progress.keep(open.id, disc.withPassages(passages, erased: changed));
  }
}
