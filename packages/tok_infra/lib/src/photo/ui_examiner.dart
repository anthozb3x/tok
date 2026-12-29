import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:tok_domain/tok_domain.dart';

/// Mesure une image avec le décodeur de Flutter, à 1000 pixels de large.
class UiExaminer implements PhotoExaminer {
  const UiExaminer();

  static const _width = 1000;

  @override
  Future<PhotoExamination?> examine(String path) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(await File(path).readAsBytes());
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      final shortSide = min(descriptor.width, descriptor.height);
      final codec = await descriptor.instantiateCodec(targetWidth: min(_width, descriptor.width));
      final image = (await codec.getNextFrame()).image;
      final octets = (await image.toByteData())!;
      final gray = _grayed(octets);
      final (brightness, sharpness) = measure(gray, image.width);
      image.dispose();
      return PhotoExamination(shortSide: shortSide, brightness: brightness, sharpness: sharpness);
    } on Exception {
      return null;
    }
  }

  static Uint8List _grayed(ByteData rgba) {
    final octets = rgba.buffer.asUint8List();
    return Uint8List.fromList([
      for (var i = 0; i < octets.length; i += 4)
        (octets[i] * 299 + octets[i + 1] * 587 + octets[i + 2] * 114) ~/ 1000,
    ]);
  }

  /// La clarté est celle du papier : neuf pixels sur dix sont plus sombres que lui ou comme lui.
  /// Pour la netteté, on compare les bords les plus raides au contraste de l'image : l'encre
  /// d'une photo nette passe du noir au blanc en un ou deux pixels.
  static (double, double) measure(Uint8List gray, int width) {
    final tri = Uint8List.fromList(gray)..sort();
    final paper = tri[tri.length * 9 ~/ 10];
    final ink = tri[tri.length ~/ 200];
    final slopes = Uint8List(gray.length);
    for (var i = 1; i < gray.length; i++) {
      if (i % width == 0 || i < width) continue;
      slopes[i] = max((gray[i] - gray[i - 1]).abs(), (gray[i] - gray[i - width]).abs());
    }
    slopes.sort();
    final stiff = slopes[slopes.length * 995 ~/ 1000];
    final contrast = max(24, paper - ink);
    return (paper / 255, min(1, stiff / contrast));
  }
}
