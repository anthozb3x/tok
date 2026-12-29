import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../base/mesures.dart';
import '../base/tons.dart';

/// Une feuille de papier clair, coins arrondis.
class CarteTok extends StatelessWidget {
  const CarteTok({super.key, required this.contenu, this.marges = larges, this.largeur});

  static const larges = EdgeInsets.symmetric(vertical: 26, horizontal: 30);
  static const etroites = EdgeInsets.symmetric(vertical: 6, horizontal: 32);
  static const partition = EdgeInsets.fromLTRB(34, 16, 34, 12);

  final Widget contenu;
  final EdgeInsets marges;
  final double? largeur;

  @override
  Widget build(BuildContext context) => Container(
    width: largeur,
    padding: marges,
    decoration: BoxDecoration(
      color: Tons.papierClair,
      borderRadius: BorderRadius.circular(Mesures.rayonCarte),
    ),
    child: Encrage(inverse: false, child: contenu),
  );
}
