import 'dart:math';

import 'package:flutter/widgets.dart';

import '../base/tons.dart';
import '../ecran/titre_ecran.dart';

/// Un jour de la semaine : son nom court, les minutes jouées et comment les écrire.
typedef JourAuPiano = ({String nom, int minutes, String temps});

/// Sept touches blanches. Plus on a joué, plus la noire descend.
class SemaineAuPiano extends StatelessWidget {
  const SemaineAuPiano({super.key, required this.jours});

  final List<JourAuPiano> jours;

  static const _hauteur = 178.0;

  @override
  Widget build(BuildContext context) {
    // Une heure remplit la touche. Au-delà, c'est la meilleure journée qui donne l'échelle.
    final sommet = jours.fold(60, (m, j) => max(m, j.minutes));
    return Row(
      spacing: 5,
      children: [
        for (final jour in jours)
          Expanded(
            child: MergeSemantics(
              child: Column(
                spacing: 2,
                children: [
                  CustomPaint(
                    size: const Size(double.infinity, _hauteur),
                    painter: _Jour(jour.minutes / sommet),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: TexteTok(jour.nom, ecriture: Ecriture.fort),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: TexteTok(jour.temps, ecriture: Ecriture.note),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Jour extends CustomPainter {
  const _Jour(this.part);

  final double part;

  @override
  void paint(Canvas toile, Size taille) {
    void touche(double largeur, double hauteur, double rayon, Color ton) => toile.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH((taille.width - largeur) / 2, 0, largeur, hauteur),
        bottomLeft: Radius.circular(rayon),
        bottomRight: Radius.circular(rayon),
      ),
      Paint()..color = ton,
    );
    touche(taille.width, taille.height, 12, Tons.papier);
    if (part <= 0) return;
    final largeur = taille.width * 0.58;
    // Une minute se voit déjà.
    touche(largeur, max(14, part * (taille.height - 10)), largeur / 2, Tons.encre);
  }

  @override
  bool shouldRepaint(_Jour ancien) => ancien.part != part;
}
