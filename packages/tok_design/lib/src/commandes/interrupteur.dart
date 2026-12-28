import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../base/mesures.dart';
import '../base/tons.dart';
import 'actionnable.dart';

class Interrupteur extends StatelessWidget {
  const Interrupteur({super.key, required this.nom, required this.actif, this.onChange});

  final String nom;
  final bool actif;
  final ValueChanged<bool>? onChange;

  @override
  Widget build(BuildContext context) {
    final basculer = onChange == null ? null : () => onChange!(!actif);
    final duree = dureeSelon(context, Mouvements.touche);
    return Semantics(
      label: nom,
      toggled: actif,
      onTap: basculer,
      excludeSemantics: true,
      child: Actionnable(
        action: basculer,
        rayon: 18,
        ressort: false,
        enfant: AnimatedContainer(
          duration: duree,
          width: 64,
          height: 36,
          decoration: BoxDecoration(
            color: actif ? Tons.encre : null,
            border: Border.all(color: Tons.encre, width: 3),
            borderRadius: BorderRadius.circular(18),
          ),
          child: AnimatedAlign(
            duration: duree,
            alignment: actif ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 18,
              height: 18,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: actif ? Tons.papierClair : Tons.encre,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
