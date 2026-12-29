import 'package:meta/meta.dart';
import 'package:tok_domain/tok_domain.dart';

@immutable
sealed class ReviewState {
  const ReviewState();
}

final class ClosedReview extends ReviewState {
  const ClosedReview();
}

/// On regarde une mesure : on l'écoute, on la valide ou on la corrige.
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

  /// « Doute 1 sur 3 ».
  final int rank;
  final int total;

  /// La correction en cours, ou `null` tant qu'on vérifie.
  final Draft? draft;

  /// L'atelier est en train d'écrire.
  final bool busy;
  final String? message;

  /// Les touches que Tok joue pendant l'écoute.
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

/// Tok joue tout le morceau, et montre la photo de la page en cours.
final class PhotoTracking extends ReviewState {
  const PhotoTracking(this.open, {required this.measure, this.tok = const {}});
  final OpenedPiece open;
  final int measure;
  final Set<Pitch> tok;

  int get page => open.checkup.pageOf(measure);
}

/// Plus aucun doute à vérifier.
final class FinishedReview extends ReviewState {
  const FinishedReview(this.open, {this.message});
  final OpenedPiece open;
  final String? message;
}
