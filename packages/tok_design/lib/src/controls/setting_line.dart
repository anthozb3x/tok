import 'package:flutter/widgets.dart';

import '../base/tones.dart';
import '../base/typo.dart';

/// A setting: its title, a hint and the control on the right.
class SettingLine extends StatelessWidget {
  const SettingLine({super.key, required this.title, this.hint, this.control});

  final String title;
  final String? hint;
  final Widget? control;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 82),
    child: Row(
      spacing: 32,
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Typo.heading()),
              if (hint != null) Text(hint!, style: Typo.note()),
            ],
          ),
        ),
        ?control,
      ],
    ),
  );
}

/// Settings one under the other, separated by a paper line.
class SettingsList extends StatelessWidget {
  const SettingsList({super.key, required this.lines});

  final List<Widget> lines;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (i, line) in lines.indexed) ...[
        if (i > 0)
          const SizedBox(
            height: 2,
            width: double.infinity,
            child: ColoredBox(color: Tones.paper),
          ),
        line,
      ],
    ],
  );
}
