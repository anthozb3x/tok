import 'package:flutter/widgets.dart';

import 'carte_tok.dart';
import 'titre_ecran.dart';

/// Un texte et son titre.
typedef TexteLong = ({String titre, String texte});

/// De longs textes à faire défiler, comme des licences.
class ListeDeTextes extends StatelessWidget {
  const ListeDeTextes({super.key, required this.textes, this.hauteur = 380});

  final List<TexteLong> textes;
  final double hauteur;

  @override
  Widget build(BuildContext context) => CarteTok(
    largeur: 1120,
    contenu: SizedBox(
      height: hauteur,
      child: ListView.separated(
        itemCount: textes.length,
        separatorBuilder: (_, _) => const SizedBox(height: 24),
        itemBuilder: (_, i) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TexteTok(textes[i].titre, ecriture: Ecriture.fort),
            TexteTok(textes[i].texte, ecriture: Ecriture.note),
          ],
        ),
      ),
    ),
  );
}
