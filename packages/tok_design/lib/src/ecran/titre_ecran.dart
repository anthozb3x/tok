import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../base/typo.dart';
import '../base/tons.dart';

/// Le grand titre d'un écran, avec une phrase dessous et parfois une note dessus.
class TitreEcran extends StatelessWidget {
  const TitreEcran(
    this.titre, {
    super.key,
    this.phrase,
    this.note,
    this.dessus,
    this.taille = Typo.tailleTitreEcran,
    this.alignement = TextAlign.center,
  });

  final String titre;

  /// Une phrase de texte courant.
  final String? phrase;

  /// Une légende courte et grasse, collée au titre.
  final String? note;
  final String? dessus;
  final double taille;
  final TextAlign alignement;

  @override
  Widget build(BuildContext context) {
    final trait = Encrage.trait(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignement == TextAlign.center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        if (dessus != null) ...[Text(dessus!, style: Typo.fort(trait)), const SizedBox(height: 8)],
        Semantics(
          header: true,
          child: Text(titre, textAlign: alignement, style: Typo.titre(taille, trait)),
        ),
        if (note != null) ...[const SizedBox(height: 2), Text(note!, style: Typo.fort(trait))],
        if (phrase != null) ...[
          const SizedBox(height: 16),
          Text(phrase!, textAlign: alignement, style: Typo.corps(trait)),
        ],
      ],
    );
  }
}

enum Ecriture { titre, chiffre, corps, note, fort }

/// Un texte courant, dans l'un des styles de la marque.
class TexteTok extends StatelessWidget {
  const TexteTok(
    this.texte, {
    super.key,
    this.ecriture = Ecriture.corps,
    this.taille,
    this.alignement = TextAlign.start,
    this.lignes,
  });

  final String texte;
  final Ecriture ecriture;

  /// Seulement pour un titre.
  final double? taille;
  final TextAlign alignement;
  final int? lignes;

  @override
  Widget build(BuildContext context) {
    final trait = Encrage.trait(context);
    final doux = Encrage.estInverse(context) ? trait : Tons.texteDoux;
    return Text(
      texte,
      textAlign: alignement,
      maxLines: lignes,
      overflow: lignes == null ? null : TextOverflow.ellipsis,
      style: switch (ecriture) {
        Ecriture.titre => Typo.titre(taille ?? Typo.tailleTitre, trait),
        Ecriture.chiffre => Typo.titre(taille ?? Typo.tailleChiffre, trait),
        Ecriture.corps => Typo.corps(trait),
        Ecriture.note => Typo.note(doux),
        Ecriture.fort => Typo.fort(trait),
      },
    );
  }
}
