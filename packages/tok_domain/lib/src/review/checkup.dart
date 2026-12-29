import 'package:meta/meta.dart';

import '../sheet/piece.dart';
import '../sheet/values.dart';

enum DoubtKind { rhythm, accidental, reported }

enum DoubtStatus { toVerify, confirmed, corrected }

/// Une mesure dont Tok, ou l'utilisateur, n'est pas sûr.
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

  /// Pour un doute de rythme, la durée lue et celle du chiffrage.
  final Beat? found;
  final Beat? expected;

  /// La note en cause, si on la connaît.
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

/// Les doutes d'un morceau. Un passage qui en contient un à vérifier se joue, mais ne se grave pas.
@immutable
class Checkup {
  const Checkup([this.doubts = const [], this.pages = const []]);

  /// La première mesure de chaque photo, pour un morceau lu sur papier.
  final List<int> pages;

  /// Le rang de la photo où se trouve [mesure].
  int pageOf(int measure) {
    final rank = pages.lastIndexWhere((start) => start <= measure);
    return rank < 0 ? 0 : rank;
  }

  final List<Doubt> doubts;

  List<Doubt> get toVerify => [
    for (final d in doubts)
      if (d.toVerify) d,
  ];

  /// Le premier doute qui empêche de graver [passage].
  Doubt? holds(Passage passage) =>
      toVerify.where((d) => d.measure >= passage.first && d.measure <= passage.last).firstOrNull;

  /// « C'est bon comme ça. »
  Checkup confirm(Doubt doubt) => Checkup([
    for (final d in doubts) identical(d, doubt) ? d.using(DoubtStatus.confirmed) : d,
  ], pages);

  /// « Cette note est fausse. » Signaler deux fois la même mesure ne fait qu'un doute.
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

/// Un geste sur la partition. L'atelier les applique dans l'ordre.
@immutable
sealed class Correction {
  const Correction(this.id);
  final NoteId id;
}

/// Une autre hauteur, une autre durée, ou les deux.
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

/// [id] est celui de la nouvelle note.
final class AddNote extends Correction {
  const AddNote(super.id, {required this.after, required this.pitch, required this.duration});
  final NoteId after;
  final Pitch pitch;
  final Beat duration;
}
