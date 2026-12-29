import 'package:flutter/widgets.dart';

import '../base/inking.dart';
import '../base/dimensions.dart';
import '../base/tones.dart';
import 'actionable.dart';

class Toggle extends StatelessWidget {
  const Toggle({super.key, required this.name, required this.active, this.onChange});

  final String name;
  final bool active;
  final ValueChanged<bool>? onChange;

  @override
  Widget build(BuildContext context) {
    final toggle = onChange == null ? null : () => onChange!(!active);
    final duration = durationIn(context, Motions.pianoKey);
    return Semantics(
      label: name,
      toggled: active,
      onTap: toggle,
      excludeSemantics: true,
      child: Actionable(
        action: toggle,
        radius: 18,
        spring: false,
        child: AnimatedContainer(
          duration: duration,
          width: 64,
          height: 36,
          decoration: BoxDecoration(
            color: active ? Tones.ink : null,
            border: Border.all(color: Tones.ink, width: 3),
            borderRadius: BorderRadius.circular(18),
          ),
          child: AnimatedAlign(
            duration: duration,
            alignment: active ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 18,
              height: 18,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: active ? Tones.lightPaper : Tones.ink,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
