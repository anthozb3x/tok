import 'package:flutter/widgets.dart';

import '../base/chemin_svg.dart';
import '../base/formes.g.dart';
import '../base/mesures.dart';
import 'forme_peinte.dart';

enum FormePochette { soleil, rondes, lune, arpege, oeil, valse }

class Pochette extends StatelessWidget {
  const Pochette({super.key, required this.forme, this.taille = Mesures.pochette});

  final FormePochette forme;
  final double taille;

  static final _chemins = <FormePochette, Path>{};

  @override
  Widget build(BuildContext context) {
    final dessin = cheminsPochettes[forme.name]!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: CustomPaint(
        size: Size.square(taille),
        painter: FormePeinte(
          chemin: _chemins[forme] ??= lireCheminSvg(
            dessin.chemin,
            remplissage: PathFillType.evenOdd,
          ),
          boite: const Rect.fromLTWH(0, 0, 190, 190),
          ton: dessin.trait,
          fond: dessin.fond,
        ),
      ),
    );
  }
}
