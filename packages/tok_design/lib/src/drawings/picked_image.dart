import 'dart:io';

import 'package:flutter/widgets.dart';

/// Une image de l'ordinateur, comme une photo de partition. Abîmée, elle laisse sa place vide.
class PickedImage extends StatelessWidget {
  const PickedImage(this.path, {super.key, this.description, this.framing = BoxFit.contain});

  final String path;

  /// Lue par les lecteurs d'écran. Sans elle, l'image est un décor.
  final String? description;
  final BoxFit framing;

  @override
  Widget build(BuildContext context) => Image.file(
    File(path),
    fit: framing,
    semanticLabel: description,
    excludeFromSemantics: description == null,
    errorBuilder: (_, _, _) => const SizedBox.expand(),
  );
}
