import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../base/mesures.dart';
import '../base/tons.dart';
import '../base/typo.dart';
import 'actionnable.dart';

enum StyleBouton { plein, clair, simple }

/// Un bouton en pilule. Avec [icone] seule, il est rond.
class BoutonTok extends StatelessWidget {
  const BoutonTok(
    this.texte, {
    super.key,
    this.style = StyleBouton.simple,
    this.action,
    this.avant,
    this.apres,
  }) : icone = null;

  /// [texte] est lu par les lecteurs d'écran.
  const BoutonTok.rond(
    this.texte, {
    super.key,
    required Widget this.icone,
    this.style = StyleBouton.simple,
    this.action,
  }) : avant = null,
       apres = null;

  final String texte;
  final StyleBouton style;
  final VoidCallback? action;
  final Widget? icone;
  final Widget? avant;
  final Widget? apres;

  @override
  Widget build(BuildContext context) {
    final (fond, trait) = switch (style) {
      StyleBouton.plein => (Encrage.trait(context), Encrage.fond(context)),
      StyleBouton.clair => (Tons.papierClair, Tons.encre),
      StyleBouton.simple => (null, Encrage.trait(context)),
    };
    final rond = icone != null;
    return Semantics(
      button: true,
      enabled: action != null,
      label: texte,
      excludeSemantics: true,
      onTap: action,
      child: Actionnable(
        action: action,
        enfant: Container(
          constraints: BoxConstraints(
            minHeight: Mesures.bouton,
            minWidth: Mesures.bouton,
            maxWidth: rond ? Mesures.bouton : double.infinity,
          ),
          padding: EdgeInsets.symmetric(horizontal: rond ? 0 : 20),
          decoration: BoxDecoration(color: fond, borderRadius: BorderRadius.circular(23)),
          child: IconTheme(
            data: IconThemeData(color: trait),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (avant != null) ...[avant!, const SizedBox(width: 10)],
                if (rond)
                  icone!
                else
                  Text(texte, style: Typo.action(trait), maxLines: 1, softWrap: false),
                if (apres != null) ...[const SizedBox(width: 10), apres!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
