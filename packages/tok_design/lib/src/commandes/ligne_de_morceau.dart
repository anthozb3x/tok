import 'package:flutter/widgets.dart';

import '../dessins/disque_dessine.dart';
import '../ecran/titre_ecran.dart';
import 'actionnable.dart';

/// Un morceau en une ligne : son petit disque, son titre et où il en est.
class LigneDeMorceau extends StatelessWidget {
  const LigneDeMorceau({
    super.key,
    required this.titre,
    required this.detail,
    required this.sillons,
    required this.action,
  });

  final String titre;
  final String detail;
  final List<Sillon?> sillons;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => SurfaceBouton(
    nom: '$titre, $detail',
    action: action,
    rayon: 12,
    enfant: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        spacing: 20,
        children: [
          DisqueDessine(sillons: sillons, taille: 72),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TexteTok(titre, ecriture: Ecriture.titre, taille: 25, lignes: 1),
                TexteTok(detail, ecriture: Ecriture.note),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
