import 'package:flutter/widgets.dart';

import '../base/tones.dart';

/// The background of an engraved take: circles every 34 px.
class GrooveBackground extends StatelessWidget {
  const GrooveBackground({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: CustomPaint(painter: _Grooves(), child: SizedBox.expand()),
  );
}

class _Grooves extends CustomPainter {
  const _Grooves();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawPaint(Paint()..color = Tones.ink);
    final stroke = Paint()
      ..color = Tones.groove
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final center = size.center(Offset.zero);
    for (var r = 33.0; r < center.distance; r += 34) {
      canvas.drawCircle(center, r, stroke);
    }
  }

  @override
  bool shouldRepaint(_Grooves old) => false;
}
