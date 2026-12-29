import 'package:flutter/widgets.dart';

import 'tones.dart';

/// Des hachures à 45°, le signe d'une erreur. [forme] découpe la zone rayée.
void paintHatching(Canvas canvas, Path shape, {double thickness = 6, double steps = 14}) {
  final zone = shape.getBounds();
  canvas.save();
  canvas.clipPath(shape);
  canvas.drawPaint(Paint()..color = Tones.lightPaper);
  final stroke = Paint()
    ..color = Tones.ink
    ..strokeWidth = thickness;
  // Un pas mesuré en travers des hachures, donc plus long à l'horizontale.
  for (var x = zone.left - zone.height; x < zone.right; x += steps * 1.4142) {
    canvas.drawLine(Offset(x, zone.bottom), Offset(x + zone.height, zone.top), stroke);
  }
  canvas.restore();
}
