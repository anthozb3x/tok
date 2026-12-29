import 'package:flutter/widgets.dart';

import '../base/tones.dart';
import '../base/typo.dart';

/// Un réglage : son titre, une aide et le contrôle à droite.
class SettingLine extends StatelessWidget {
  const SettingLine({super.key, required this.title, this.hint, this.review});

  final String title;
  final String? hint;
  final Widget? review;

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
        ?review,
      ],
    ),
  );
}

/// Des réglages l'un sous l'autre, séparés par un trait de papier.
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
