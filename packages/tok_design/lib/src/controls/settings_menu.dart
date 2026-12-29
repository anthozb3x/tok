import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../base/inking.dart';
import '../base/tones.dart';
import '../base/typo.dart';
import '../screen/screen_title.dart';
import 'actionable.dart';

/// The settings pages, one under the other. The open one is underlined.
class SettingsMenu extends StatelessWidget {
  const SettingsMenu({
    super.key,
    required this.title,
    required this.pages,
    required this.open,
    required this.onChoice,
  });

  final String title;
  final List<String> pages;
  final int open;
  final ValueChanged<int> onChoice;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 230,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: ScreenTitle(title, size: 50, alignment: TextAlign.start),
        ),
        for (final (i, page) in pages.indexed)
          ButtonSurface(
            name: page,
            action: () => onChoice(i),
            radius: 4,
            chosen: i == open,
            keys: {
              LogicalKeyboardKey.arrowDown: () => onChoice((i + 1) % pages.length),
              LogicalKeyboardKey.arrowUp: () => onChoice((i - 1) % pages.length),
            },
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: i == open
                    ? Border(bottom: BorderSide(color: Inking.stroke(context), width: 6))
                    : null,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(page, style: Typo.title(40, i == open ? Tones.ink : Tones.softText)),
              ),
            ),
          ),
      ],
    ),
  );
}
