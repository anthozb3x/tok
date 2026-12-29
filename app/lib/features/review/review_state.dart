import 'package:meta/meta.dart';
import 'package:tok_domain/tok_domain.dart';

@immutable
sealed class ReviewState {
  const ReviewState();
}

final class ClosedReview extends ReviewState {
  const ClosedReview();
}

/// We look at a measure: listen to it, confirm it or correct it.
final class Verification extends ReviewState {
  const Verification({
    required this.open,
    required this.doubt,
    required this.rank,
    required this.total,
    this.draft,
    this.busy = false,
    this.message,
    this.tok = const {},
  });

  final OpenedPiece open;
  final Doubt doubt;

  /// "Doubt 1 of 3".
  final int rank;
  final int total;

  /// The correction in progress, or `null` while checking.
  final Draft? draft;

  /// The atelier is writing.
  final bool busy;
  final String? message;

  /// The keys Tok plays while listening.
  final Set<Pitch> tok;

  Passage get passage =>
      open.piece.passages.firstWhere((p) => doubt.measure >= p.first && doubt.measure <= p.last);
  Measure get measure => open.piece.measures[doubt.measure - 1];

  Verification copy({Draft? Function()? draft, bool? busy, String? message, Set<Pitch>? tok}) =>
      Verification(
        open: open,
        doubt: doubt,
        rank: rank,
        total: total,
        draft: draft == null ? this.draft : draft(),
        busy: busy ?? this.busy,
        message: message,
        tok: tok ?? this.tok,
      );
}

/// Tok plays the whole piece, and shows the photo of the current page.
final class PhotoTracking extends ReviewState {
  const PhotoTracking(this.open, {required this.measure, this.tok = const {}});
  final OpenedPiece open;
  final int measure;
  final Set<Pitch> tok;

  int get page => open.checkup.pageOf(measure);
}

/// No doubt left to check.
final class FinishedReview extends ReviewState {
  const FinishedReview(this.open, {this.message});
  final OpenedPiece open;
  final String? message;
}
