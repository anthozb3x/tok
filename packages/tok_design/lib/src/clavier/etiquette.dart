import 'dart:math';

import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../commandes/bouton_tok.dart';
import 'geometrie_clavier.dart';

/// Une action posée sur une touche : la jouer ou cliquer fait la même chose.
class Etiquette extends StatelessWidget {
  const Etiquette({
    super.key,
    required this.touche,
    required this.texte,
    required this.action,
    this.principale = false,
  });

  final int touche;
  final String texte;
  final bool principale;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) =>
      BoutonTok(texte, style: principale ? StyleBouton.plein : StyleBouton.simple, action: action);
}

/// Pose les étiquettes au-dessus de leur touche, sans qu'elles se chevauchent.
class RangeeEtiquettes extends StatelessWidget {
  const RangeeEtiquettes({super.key, required this.etiquettes, required this.plage});

  final List<Etiquette> etiquettes;
  final PlageDeTouches plage;

  @override
  Widget build(BuildContext context) {
    final touches = plage.placer([for (final e in etiquettes) e.touche]);
    final trait = Encrage.trait(context);
    return CustomMultiChildLayout(
      delegate: _Placement(touches, plage),
      children: [
        for (var i = 0; i < etiquettes.length; i++) ...[
          LayoutId(id: i, child: etiquettes[i]),
          LayoutId(
            id: 'trait $i',
            child: DecoratedBox(
              decoration: BoxDecoration(color: trait, borderRadius: BorderRadius.circular(2)),
            ),
          ),
        ],
      ],
    );
  }
}

class _Placement extends MultiChildLayoutDelegate {
  _Placement(this.touches, this.plage);

  static const _bord = 8.0;
  static const _espace = 6.0;
  static const _trait = Size(4, 24);

  final List<int> touches;
  final PlageDeTouches plage;

  @override
  void performLayout(Size taille) {
    final geometrie = GeometrieClavier.de(plage, taille.width);
    final largeurs = <double>[];
    final gauches = <double>[];
    var fin = _bord;
    for (var i = 0; i < touches.length; i++) {
      final boite = layoutChild(i, BoxConstraints.loose(taille));
      largeurs.add(boite.width);
      gauches.add(max(fin, geometrie.centre(touches[i]) - boite.width / 2));
      fin = gauches[i] + boite.width + _espace;
    }
    // Ce qui dépasse à droite repousse les étiquettes vers la gauche.
    var limite = taille.width - _bord;
    for (var i = touches.length - 1; i >= 0; i--) {
      gauches[i] = min(gauches[i], limite - largeurs[i]);
      limite = gauches[i] - _espace;
    }
    final hautTrait = taille.height - _trait.height - 4;
    for (var i = 0; i < touches.length; i++) {
      positionChild(i, Offset(gauches[i], 0));
      layoutChild('trait $i', BoxConstraints.tight(_trait));
      positionChild('trait $i', Offset(geometrie.centre(touches[i]) - 2, hautTrait));
    }
  }

  @override
  bool shouldRelayout(_Placement ancien) => true;
}
