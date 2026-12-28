import 'package:flutter/widgets.dart';

import 'tons.dart';

/// Des hachures à 45°, le signe d'une erreur. [forme] découpe la zone rayée.
void peindreHachures(Canvas toile, Path forme, {double epaisseur = 6, double pas = 14}) {
  final zone = forme.getBounds();
  toile.save();
  toile.clipPath(forme);
  toile.drawPaint(Paint()..color = Tons.papierClair);
  final trait = Paint()
    ..color = Tons.encre
    ..strokeWidth = epaisseur;
  // Un pas mesuré en travers des hachures, donc plus long à l'horizontale.
  for (var x = zone.left - zone.height; x < zone.right; x += pas * 1.4142) {
    toile.drawLine(Offset(x, zone.bottom), Offset(x + zone.height, zone.top), trait);
  }
  toile.restore();
}
