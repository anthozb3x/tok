import 'package:flutter/widgets.dart';

import '../base/tons.dart';
import '../base/typo.dart';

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
  final ImageProvider image;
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
        child: Image(
          image: image,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const SizedBox.expand(),
        ),
      ),
      Text(avertissement == null ? titre : '$titre, $avertissement', style: Typo.fort()),
    ],
  );
}
