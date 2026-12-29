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
    if (failure == null) await _eraseTake(open, draft.measure);
    return failure;
  }

  /// The take of the corrected passage no longer matches its notes.
  Future<void> _eraseTake(OpenedPiece open, int measure) async {
    final passages = open.piece.passages;
    final passage = passages.firstWhere((p) => measure >= p.first && measure <= p.last);
    final disc = await _progress.read(open.id, passages: passages.length);
    if (disc.take(passage.number) == null) return;
    await _progress.keep(open.id, disc.withPassages(passages.length, erased: {passage.number}));
  }

  Future<ImportFailure?> cancel(OpenedPiece open) => _pieces.undoCorrection(open.id);
}
