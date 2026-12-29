import 'package:tok_domain/tok_domain.dart';

/// Écrit une correction, ou revient dessus. Les prises des autres passages restent.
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

  /// La prise du passage corrigé ne correspond plus à ses notes.
  Future<void> _eraseTake(OpenedPiece open, int measure) async {
    final passages = open.piece.passages;
    final passage = passages.firstWhere((p) => measure >= p.first && measure <= p.last);
    final disc = await _progress.read(open.id, passages: passages.length);
    if (disc.take(passage.number) == null) return;
    await _progress.keep(open.id, disc.withPassages(passages.length, erased: {passage.number}));
  }

  Future<ImportFailure?> cancel(OpenedPiece open) => _pieces.undoCorrection(open.id);
}
