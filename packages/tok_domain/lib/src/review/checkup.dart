import 'package:meta/meta.dart';

import '../sheet/piece.dart';
import '../sheet/values.dart';

enum DoubtKind { rhythm, accidental, reported }

enum DoubtStatus { toVerify, confirmed, corrected }

/// A measure Tok, or the user, is not sure of.
@immutable
class Doubt {
  const Doubt({
    required this.kind,
    required this.measure,
    required this.hand,
    this.status = DoubtStatus.toVerify,
    this.found,
    this.expected,
    this.note,
  });

  final DoubtKind kind;
  final int measure;
  final Hand hand;
  final DoubtStatus status;

  /// For a rhythm doubt, the duration read and the one of the time signature.
  final Beat? found;
  final Beat? expected;

  /// The note in question, if known.
  final NoteId? note;

  bool get toVerify => status == DoubtStatus.toVerify;

  Doubt using(DoubtStatus status) => Doubt(
    kind: kind,
    measure: measure,
    hand: hand,
    status: status,
    found: found,
    expected: expected,
    note: note,
  );
}

/// The doubts of a piece. A passage with one to check can be played, but not engraved.
@immutable
class Checkup {
  const Checkup([this.doubts = const [], this.pages = const []]);

  /// The first measure of each photo, for a piece read from paper.
  final List<int> pages;

  /// The rank of the photo [measure] is on.
  int pageOf(int measure) {
    final rank = pages.lastIndexWhere((start) => start <= measure);
    return rank < 0 ? 0 : rank;
  }

  final List<Doubt> doubts;

  List<Doubt> get toVerify => [
    for (final d in doubts)
      if (d.toVerify) d,
  ];

  /// The first doubt that keeps [passage] from being engraved.
  Doubt? holds(Passage passage) =>
      toVerify.where((d) => d.measure >= passage.first && d.measure <= passage.last).firstOrNull;

  /// "It's fine as it is."
  Checkup confirm(Doubt doubt) => Checkup([
    for (final d in doubts) identical(d, doubt) ? d.using(DoubtStatus.confirmed) : d,
  ], pages);

  /// "This note is wrong." Reporting the same measure twice makes a single doubt.
  Checkup report(int measure, Hand hand) =>
      doubts.any(
        (d) => d.toVerify && d.kind == DoubtKind.reported && d.measure == measure && d.hand == hand,
      )
      ? this
      : Checkup(
          [...doubts, Doubt(kind: DoubtKind.reported, measure: measure, hand: hand)]
            ..sort((a, b) => a.measure - b.measure),
          pages,
        );
}

/// An edit of the score. The atelier applies them in order.
@immutable
sealed class Correction {
  const Correction(this.id);
  final NoteId id;
}

/// Another pitch, another duration, or both.
final class ChangeNote extends Correction {
  const ChangeNote(super.id, {this.pitch, this.duration});
  final Pitch? pitch;
  final Beat? duration;
}

final class PutRest extends Correction {
  const PutRest(super.id);
}

final class DeleteNote extends Correction {
  const DeleteNote(super.id);
}

/// [id] is the new note's.
final class AddNote extends Correction {
  const AddNote(super.id, {required this.after, required this.pitch, required this.duration});
  final NoteId after;
  final Pitch pitch;
  final Beat duration;
}
