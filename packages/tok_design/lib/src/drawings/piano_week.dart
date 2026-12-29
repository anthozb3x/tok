import 'dart:math';

import 'package:flutter/widgets.dart';

import '../base/tones.dart';
import '../screen/screen_title.dart';

/// Un jour de la semaine : son nom court, les minutes jouées et comment les écrire.
typedef PianoDay = ({String name, int minutes, String time});

/// Sept touches blanches. Plus on a joué, plus la noire descend.
class PianoWeek extends StatelessWidget {
  const PianoWeek({super.key, required this.days});

  final List<PianoDay> days;

  static const _height = 178.0;

  @override
  Widget build(BuildContext context) {
    // Une heure remplit la touche. Au-delà, c'est la meilleure journée qui donne l'échelle.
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
    // Une minute se voit déjà.
    pianoKey(width, max(14, part * (size.height - 10)), width / 2, Tones.ink);
  }

  @override
  bool shouldRepaint(_Day old) => old.part != part;
}
