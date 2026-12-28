import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../base/tons.dart';
import 'actionnable.dart';

/// Un curseur de 0 à 1. Les flèches avancent d'un pas de 0,05.
class CurseurTok extends StatelessWidget {
  const CurseurTok({super.key, required this.nom, required this.valeur, this.onChange});

  static const _largeur = 300.0;
  static const _bouton = 34.0;

  final String nom;
  final double valeur;
  final ValueChanged<double>? onChange;

  void _regler(double v) => onChange?.call(v.clamp(0, 1).toDouble());
  void _glisser(Offset point) => _regler((point.dx - _bouton / 2) / (_largeur - _bouton));

  @override
  Widget build(BuildContext context) {
    void plus() => _regler(valeur + 0.05);
    void moins() => _regler(valeur - 0.05);
    String pourcent(double v) => '${(v.clamp(0, 1) * 100).round()} %';
    return Semantics(
      slider: true,
      label: nom,
      value: pourcent(valeur),
      increasedValue: pourcent(valeur + 0.05),
      decreasedValue: pourcent(valeur - 0.05),
      onIncrease: plus,
      onDecrease: moins,
      child: Actionnable(
        rayon: 14,
        ressort: false,
        touches: {
          LogicalKeyboardKey.arrowRight: plus,
          LogicalKeyboardKey.arrowUp: plus,
          LogicalKeyboardKey.arrowLeft: moins,
          LogicalKeyboardKey.arrowDown: moins,
        },
        enfant: GestureDetector(
          onTapDown: (d) => _glisser(d.localPosition),
          onHorizontalDragUpdate: (d) => _glisser(d.localPosition),
          child: CustomPaint(
            size: const Size(_largeur, _bouton),
            painter: _Curseur(valeur.clamp(0, 1).toDouble()),
          ),
        ),
      ),
    );
  }
}

class _Curseur extends CustomPainter {
  const _Curseur(this.valeur);

  final double valeur;

  @override
  void paint(Canvas toile, Size taille) {
    final encre = Paint()..color = Tons.encre;
    final milieu = taille.height / 2;
    toile.drawRRect(
      RRect.fromLTRBR(0, milieu - 4, taille.width, milieu + 4, const Radius.circular(4)),
      encre,
    );
    final centre = Offset(milieu + valeur * (taille.width - taille.height), milieu);
    toile.drawCircle(centre, milieu, encre);
    toile.drawCircle(centre, milieu - 3, Paint()..color = Tons.papierClair);
    toile.drawCircle(centre, milieu - 8, encre);
  }

  @override
  bool shouldRepaint(_Curseur ancien) => ancien.valeur != valeur;
}
