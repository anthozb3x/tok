import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../base/tons.dart';
import '../base/typo.dart';
import '../ecran/titre_ecran.dart';
import 'actionnable.dart';

/// Les pages des réglages, l'une sous l'autre. Celle qui est ouverte est soulignée.
class MenuDeReglages extends StatelessWidget {
  const MenuDeReglages({
    super.key,
    required this.titre,
    required this.pages,
    required this.ouverte,
    required this.onChoix,
  });

  final String titre;
  final List<String> pages;
  final int ouverte;
  final ValueChanged<int> onChoix;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 230,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: TitreEcran(titre, taille: 50, alignement: TextAlign.start),
        ),
        for (final (i, page) in pages.indexed)
          SurfaceBouton(
            nom: page,
            action: () => onChoix(i),
            rayon: 4,
            choisie: i == ouverte,
            touches: {
              LogicalKeyboardKey.arrowDown: () => onChoix((i + 1) % pages.length),
              LogicalKeyboardKey.arrowUp: () => onChoix((i - 1) % pages.length),
            },
            enfant: DecoratedBox(
              decoration: BoxDecoration(
                border: i == ouverte
                    ? Border(bottom: BorderSide(color: Encrage.trait(context), width: 6))
                    : null,
              ),
              child: Text(page, style: Typo.titre(40, i == ouverte ? Tons.encre : Tons.texteDoux)),
            ),
          ),
      ],
    ),
  );
}
