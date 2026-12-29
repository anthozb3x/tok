import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../base/mesures.dart';
import '../base/tons.dart';
import '../base/typo.dart';
import 'actionnable.dart';

/// Un choix parmi quelques mots. Les flèches passent de l'un à l'autre.
class ChoixSegmente extends StatelessWidget {
  const ChoixSegmente({
    super.key,
    required this.nom,
    required this.choix,
    required this.actif,
    this.onChoix,
  });

  final String nom;
  final List<String> choix;

  /// Le rang choisi, ou -1 si aucun ne l'est.
  final int actif;
  final ValueChanged<int>? onChoix;

  void _aller(int rang) {
    if (rang >= 0 && rang < choix.length) onChoix?.call(rang);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: nom,
    container: true,
    explicitChildNodes: true,
    child: Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Tons.papier, borderRadius: BorderRadius.circular(26)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [for (var i = 0; i < choix.length; i++) _segment(i)],
      ),
    ),
  );

  Widget _segment(int i) => Semantics(
    label: choix[i],
    inMutuallyExclusiveGroup: true,
    checked: i == actif,
    onTap: () => _aller(i),
    excludeSemantics: true,
    child: Actionnable(
      action: () => _aller(i),
      ressort: false,
      rayon: 22,
      touches: {
        LogicalKeyboardKey.arrowLeft: () => _aller(actif - 1),
        LogicalKeyboardKey.arrowRight: () => _aller(actif + 1),
      },
      enfant: Container(
        constraints: const BoxConstraints(minHeight: Mesures.bouton - 2),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: i == actif ? Tons.encre : null,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Text(choix[i], style: Typo.action(i == actif ? Tons.papier : Tons.encre))],
        ),
      ),
    ),
  );
}
