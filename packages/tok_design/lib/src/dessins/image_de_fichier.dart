import 'dart:io';

import 'package:flutter/widgets.dart';

/// Une image de l'ordinateur, comme une photo de partition. Abîmée, elle laisse sa place vide.
class ImageDeFichier extends StatelessWidget {
  const ImageDeFichier(this.chemin, {super.key, this.description, this.cadrage = BoxFit.contain});

  final String chemin;

  /// Lue par les lecteurs d'écran. Sans elle, l'image est un décor.
  final String? description;
  final BoxFit cadrage;

  @override
  Widget build(BuildContext context) => Image.file(
    File(chemin),
    fit: cadrage,
    semanticLabel: description,
    excludeFromSemantics: description == null,
    errorBuilder: (_, _, _) => const SizedBox.expand(),
  );
}
