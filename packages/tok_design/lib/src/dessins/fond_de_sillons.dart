import 'package:flutter/widgets.dart';

import '../base/tons.dart';

/// Le fond de la prise gravée : des cercles tous les 34 px.
class FondDeSillons extends StatelessWidget {
  const FondDeSillons({super.key});

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: CustomPaint(painter: _Sillons(), child: SizedBox.expand()),
  );
}

class _Sillons extends CustomPainter {
  const _Sillons();

  @override
  void paint(Canvas toile, Size taille) {
    toile.clipRect(Offset.zero & taille);
    toile.drawPaint(Paint()..color = Tons.encre);
    final trait = Paint()
      ..color = Tons.sillon
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final centre = taille.center(Offset.zero);
    for (var r = 33.0; r < centre.distance; r += 34) {
      toile.drawCircle(centre, r, trait);
    }
  }

  @override
  bool shouldRepaint(_Sillons ancien) => false;
}
