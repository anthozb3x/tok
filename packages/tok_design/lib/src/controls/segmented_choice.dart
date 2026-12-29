import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../base/dimensions.dart';
import '../base/tones.dart';
import '../base/typo.dart';
import 'actionable.dart';

/// Un choix parmi quelques mots. Les flèches passent de l'un à l'autre.
class SegmentedChoice extends StatelessWidget {
  const SegmentedChoice({
    super.key,
    required this.name,
    required this.choice,
    required this.active,
    this.onChoice,
  });

  final String name;
  final List<String> choice;

  /// Le rang choisi, ou -1 si aucun ne l'est.
  final int active;
  final ValueChanged<int>? onChoice;

  void _go(int rank) {
    if (rank >= 0 && rank < choice.length) onChoice?.call(rank);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: name,
    container: true,
    explicitChildNodes: true,
    child: Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Tones.paper, borderRadius: BorderRadius.circular(26)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [for (var i = 0; i < choice.length; i++) _segment(i)],
      ),
    ),
  );

  Widget _segment(int i) => Semantics(
    label: choice[i],
    inMutuallyExclusiveGroup: true,
    checked: i == active,
    onTap: () => _go(i),
    excludeSemantics: true,
    child: Actionable(
      action: () => _go(i),
      spring: false,
      radius: 22,
      keys: {
        LogicalKeyboardKey.arrowLeft: () => _go(active - 1),
        LogicalKeyboardKey.arrowRight: () => _go(active + 1),
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: Dimensions.button - 2),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: i == active ? Tones.ink : null,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Text(choice[i], style: Typo.action(i == active ? Tones.paper : Tones.ink))],
        ),
      ),
    ),
  );
}
