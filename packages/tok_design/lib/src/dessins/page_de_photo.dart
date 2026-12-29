import 'package:flutter/widgets.dart';

import '../base/tons.dart';
import '../base/typo.dart';
import 'image_de_fichier.dart';

/// Une partition qu'on n'arrive pas à lire : des vagues qui s'épaississent.
class PhotoFloue extends StatelessWidget {
  const PhotoFloue({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: const CustomPaint(size: Size(400, 200), painter: _Vagues()),
    ),
  );
}

class _Vagues extends CustomPainter {
  const _Vagues();

  // De la plus floue à la plus nette, sans autre teinte que celles de la palette.
  static const _tons = [
    Tons.toucheEteinte,
    Tons.papierSombre,
    Tons.papierSombre,
    Tons.litClavier,
    Tons.dejaJoue,
    Tons.portee,
  ];

  @override
  void paint(Canvas toile, Size taille) {
    toile.drawPaint(Paint()..color = Tons.papierClair);
    for (final (i, ton) in _tons.indexed) {
      final vague = Path()..moveTo(20 + 8.0 * i, 40 + 22.0 * i);
      for (var v = 0; v < 4; v++) {
        vague.relativeQuadraticBezierTo(40, v.isEven ? -26 : 26, 80, 0);
      }
      toile.drawPath(
        vague,
        Paint()
          ..color = ton
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16.0 - i
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_Vagues ancien) => false;
}

/// Une page de partition prise en photo, avec ce qui ne va pas dessous.
class PageDePhoto extends StatelessWidget {
  const PageDePhoto({
    super.key,
    required this.titre,
    required this.image,
    this.avertissement,
    this.largeur = 178,
  });

  final String titre;

  /// Le chemin de la photo.
  final String image;
  final String? avertissement;
  final double largeur;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      Container(
        width: largeur,
        height: largeur * 204 / 150,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Tons.papierClair,
          borderRadius: BorderRadius.circular(12),
          border: avertissement == null ? null : Border.all(color: Tons.encre, width: 4),
        ),
        child: ImageDeFichier(image, cadrage: BoxFit.cover),
      ),
      Text(avertissement == null ? titre : '$titre, $avertissement', style: Typo.fort()),
    ],
  );
}
