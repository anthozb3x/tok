import 'package:flutter/widgets.dart';

import 'tones.dart';

/// 45° hatching, the sign of a mistake. [shape] cuts out the striped area.
void paintHatching(Canvas canvas, Path shape, {double thickness = 6, double steps = 14}) {
  final zone = shape.getBounds();
  canvas.save();
  canvas.clipPath(shape);
  canvas.drawPaint(Paint()..color = Tones.lightPaper);
  final stroke = Paint()
    ..color = Tones.ink
    ..strokeWidth = thickness;
  // A step measured across the hatching, so longer horizontally.
  for (var x = zone.left - zone.height; x < zone.right; x += steps * 1.4142) {
    canvas.drawLine(Offset(x, zone.bottom), Offset(x + zone.height, zone.top), stroke);
  }
  canvas.restore();
}
