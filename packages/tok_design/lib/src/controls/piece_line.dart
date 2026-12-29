import 'package:flutter/widgets.dart';

import '../drawings/drawn_disc.dart';
import '../screen/screen_title.dart';
import 'actionable.dart';

/// Un morceau en une ligne : son petit disque, son titre et où il en est.
class PieceLine extends StatelessWidget {
  const PieceLine({
    super.key,
    required this.title,
    required this.detail,
    required this.grooves,
    required this.action,
  });

  final String title;
  final String detail;
  final List<Groove?> grooves;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => ButtonSurface(
    name: '$title, $detail',
    action: action,
    radius: 12,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        spacing: 20,
        children: [
          DrawnDisc(grooves: grooves, size: 72),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TokText(title, role: TextRole.title, size: 25, lines: 1),
                TokText(detail, role: TextRole.note),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
