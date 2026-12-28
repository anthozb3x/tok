import 'package:flutter/widgets.dart';

import '../base/tons.dart';

/// Le câble et la prise du clavier. [debranchee] ajoute des éclats.
class PriseDessinee extends StatelessWidget {
  const PriseDessinee({super.key, this.sens = Axis.horizontal, this.debranchee = false});

  final Axis sens;
  final bool debranchee;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: sens == Axis.vertical ? const Size(144, 400) : const Size(560, 144),
      painter: _Prise(sens, debranchee),
    ),
  );
}

class _Prise extends CustomPainter {
  const _Prise(this.sens, this.debranchee);

  final Axis sens;
  final bool debranchee;

  @override
  void paint(Canvas toile, Size taille) {
    final debout = sens == Axis.vertical;
    if (debout) {
      toile.translate(0, taille.height);
      toile.rotate(-1.5707963);
    }
    toile.translate(0, -20);
    final encre = Paint()..color = Tons.encre;
    final sombre = Paint()..color = Tons.papierSombre;
    final papier = Paint()..color = Tons.papier;
    void boite(double x, double y, double l, double h, double rayon, Paint ton) =>
        toile.drawRRect(RRect.fromLTRBR(x, y, x + l, y + h, Radius.circular(rayon)), ton);

    toile.drawRect(Rect.fromLTRB(debout ? -400 : 0, 83, 150, 101), encre);
    boite(140, 48, 92, 88, 30, encre);
    boite(218, 61, 62, 62, 8, encre);
    toile.drawCircle(const Offset(258, 80), 7, papier);
    toile.drawCircle(const Offset(258, 104), 7, papier);
    if (debranchee) {
      final eclat = Paint()
        ..color = Tons.encre
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round;
      toile.drawLine(const Offset(316, 60), const Offset(336, 40), eclat);
      toile.drawLine(const Offset(326, 92), const Offset(352, 92), eclat);
      toile.drawLine(const Offset(316, 124), const Offset(336, 144), eclat);
    }
    if (debout) toile.translate(-80, 0);
    boite(392, 20, 70, 144, 22, sombre);
    boite(392, 54, 40, 76, 8, papier);
    if (!debout) toile.drawRect(const Rect.fromLTRB(462, 83, 560, 101), sombre);
  }

  @override
  bool shouldRepaint(_Prise ancien) => ancien.sens != sens || ancien.debranchee != debranchee;
}
