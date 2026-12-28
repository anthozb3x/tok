import 'package:flutter/widgets.dart';

import '../base/chemin_svg.dart';
import '../base/encrage.dart';
import '../base/formes.g.dart';
import 'forme_peinte.dart';

class LogoTok extends StatelessWidget {
  const LogoTok({super.key, this.taille = 100});

  final double taille;

  static final _mot = lireCheminSvg(cheminMot, remplissage: PathFillType.evenOdd);

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'tok',
    image: true,
    child: CustomPaint(
      size: Size(taille, taille * boiteMot.height / boiteMot.width),
      painter: FormePeinte(
        chemin: _mot,
        boite: Offset.zero & boiteMot,
        ton: Encrage.trait(context),
      ),
    ),
  );
}
