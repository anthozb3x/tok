import 'dart:io';

import 'package:flutter/widgets.dart';

/// A picture from the computer, like the photo of a score. Damaged, it leaves its place empty.
class PickedImage extends StatelessWidget {
  const PickedImage(this.path, {super.key, this.description, this.framing = BoxFit.contain});

  final String path;

  /// Read by screen readers. Without it, the picture is decoration.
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
