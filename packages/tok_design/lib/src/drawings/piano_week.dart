import 'dart:math';

import 'package:flutter/widgets.dart';

import '../base/tones.dart';
import '../screen/screen_title.dart';

/// A day of the week: its short name, the minutes played and how to write them.
typedef PianoDay = ({String name, int minutes, String time});

/// Seven white keys. The more we played, the lower the black one goes.
class PianoWeek extends StatelessWidget {
  const PianoWeek({super.key, required this.days});

  final List<PianoDay> days;

  static const _height = 178.0;

  @override
  Widget build(BuildContext context) {
    // One hour fills the key. Beyond, the best day sets the scale.
    final peak = days.fold(60, (m, j) => max(m, j.minutes));
    return Row(
      spacing: 5,
      children: [
        for (final day in days)
          Expanded(
            child: MergeSemantics(
              child: Column(
                spacing: 2,
                children: [
                  CustomPaint(
                    size: const Size(double.infinity, _height),
                    painter: _Day(day.minutes / peak),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: TokText(day.name, role: TextRole.loud),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: TokText(day.time, role: TextRole.note),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Day extends CustomPainter {
  const _Day(this.part);

  final double part;

  @override
  void paint(Canvas canvas, Size size) {
    void pianoKey(double width, double height, double radius, Color tone) => canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH((size.width - width) / 2, 0, width, height),
        bottomLeft: Radius.circular(radius),
        bottomRight: Radius.circular(radius),
      ),
      Paint()..color = tone,
    );
    pianoKey(size.width, size.height, 12, Tones.paper);
    if (part <= 0) return;
    final width = size.width * 0.58;
    // One minute already shows.
    pianoKey(width, max(14, part * (size.height - 10)), width / 2, Tones.ink);
  }

  @override
  bool shouldRepaint(_Day old) => old.part != part;
}
