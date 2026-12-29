import 'package:flutter/widgets.dart';

import '../base/tones.dart';

/// Le câble et la prise du clavier. [debranchee] ajoute des éclats.
class DrawnTake extends StatelessWidget {
  const DrawnTake({super.key, this.direction = Axis.horizontal, this.unplugged = false});

  final Axis direction;
  final bool unplugged;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: direction == Axis.vertical ? const Size(144, 400) : const Size(560, 144),
      painter: _Take(direction, unplugged),
    ),
  );
}

class _Take extends CustomPainter {
  const _Take(this.direction, this.unplugged);

  final Axis direction;
  final bool unplugged;

  @override
  void paint(Canvas canvas, Size size) {
    final standing = direction == Axis.vertical;
    if (standing) {
      canvas.translate(0, size.height);
      canvas.rotate(-1.5707963);
    }
    canvas.translate(0, -20);
    final ink = Paint()..color = Tones.ink;
    final dark = Paint()..color = Tones.darkPaper;
    final paper = Paint()..color = Tones.paper;
    void box(double x, double y, double l, double h, double radius, Paint tone) =>
        canvas.drawRRect(RRect.fromLTRBR(x, y, x + l, y + h, Radius.circular(radius)), tone);

    canvas.drawRect(Rect.fromLTRB(standing ? -400 : 0, 83, 150, 101), ink);
    box(140, 48, 92, 88, 30, ink);
    box(218, 61, 62, 62, 8, ink);
    canvas.drawCircle(const Offset(258, 80), 7, paper);
    canvas.drawCircle(const Offset(258, 104), 7, paper);
    if (unplugged) {
      final burst = Paint()
        ..color = Tones.ink
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(316, 60), const Offset(336, 40), burst);
      canvas.drawLine(const Offset(326, 92), const Offset(352, 92), burst);
      canvas.drawLine(const Offset(316, 124), const Offset(336, 144), burst);
    }
    if (standing) canvas.translate(-80, 0);
    box(392, 20, 70, 144, 22, dark);
    box(392, 54, 40, 76, 8, paper);
    if (!standing) canvas.drawRect(const Rect.fromLTRB(462, 83, 560, 101), dark);
  }

  @override
  bool shouldRepaint(_Take old) => old.direction != direction || old.unplugged != unplugged;
}
