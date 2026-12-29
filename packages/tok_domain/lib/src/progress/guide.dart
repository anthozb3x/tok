import '../play/play_values.dart';
import '../sheet/piece.dart';
import '../sheet/values.dart';
import 'disc.dart';

/// A passage to engrave with these hands. [passage] is its number.
typedef PassageStep = ({int passage, PlayedHands hands});

/// The way through a piece: each hand of a passage, then both, then the next passage.
class Guide {
  Guide(Piece piece, this._disc)
    : steps = [
        for (final p in piece.passages)
          for (final hands in _handsOf(piece, p)) (passage: p.number, hands: hands),
      ];

  final Disc _disc;
  final List<PassageStep> steps;

  static List<PlayedHands> _handsOf(Piece piece, Passage passage) {
    final hands = {
      for (final n in piece.notesOf(passage))
        if (!n.grace) n.hand,
    };
    return [
      if (hands.contains(Hand.right)) PlayedHands.right,
      if (hands.contains(Hand.left)) PlayedHands.left,
      if (hands.length == 2) PlayedHands.both,
    ];
  }

  /// Playing both hands is also playing each.
  bool isDone(PassageStep step) =>
      _disc.takeWith(step.passage, step.hands) != null ||
      _disc.takeWith(step.passage, PlayedHands.both) != null;

  PassageStep? get first => steps.where((s) => !isDone(s)).firstOrNull;

  /// What to do after [step]: further on, then what was skipped. Never [step] again.
  PassageStep? after(PassageStep step) {
    final rank = steps.indexOf(step);
    final others = [...steps.skip(rank + 1), if (rank > 0) ...steps.take(rank)];
    return others.where((s) => !isDone(s)).firstOrNull;
  }
}
