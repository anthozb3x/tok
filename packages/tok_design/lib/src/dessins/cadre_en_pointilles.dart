import 'package:flutter/widgets.dart';

import '../base/tons.dart';

/// Un contour en tirets : une place à remplir.
class CadreEnPointilles extends StatelessWidget {
  const CadreEnPointilles({
    super.key,
    required this.enfant,
    this.rayon = 8,
    this.ton = Tons.encre,
    this.marge = 14,
  });

  /// Une place vide de la taille d'une pochette.
  const CadreEnPointilles.vide({super.key, double taille = 190})
    : enfant = const SizedBox.shrink(),
      rayon = 8,
      ton = Tons.papierSombre,
      marge = taille / 2;

  final Widget enfant;
  final double rayon;
  final Color ton;
  final double marge;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _Tirets(ton, rayon),
    child: Padding(padding: EdgeInsets.all(marge), child: enfant),
  );
}

class _Tirets extends CustomPainter {
  const _Tirets(this.ton, this.rayon);

  final Color ton;
  final double rayon;

  @override
  void paint(Canvas toile, Size taille) {
    final contour = Path()
      ..addRRect(
        RRect.fromRectAndRadius((Offset.zero & taille).deflate(2), Radius.circular(rayon)),
      );
    final trait = Paint()
      ..color = ton
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    for (final ligne in contour.computeMetrics()) {
      for (var d = 0.0; d < ligne.length; d += 14) {
        toile.drawPath(ligne.extractPath(d, d + 8), trait);
      }
    }
  }

  @override
  bool shouldRepaint(_Tirets ancien) => ancien.ton != ton || ancien.rayon != rayon;
}
