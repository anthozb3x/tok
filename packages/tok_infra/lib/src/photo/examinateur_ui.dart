import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:tok_domaine/tok_domaine.dart';

/// Mesure une image avec le décodeur de Flutter, à 1000 pixels de large.
class ExaminateurUi implements ExaminateurDePhotos {
  const ExaminateurUi();

  static const _largeur = 1000;

  @override
  Future<ExamenDePhoto?> examiner(String chemin) async {
    try {
      final tampon = await ui.ImmutableBuffer.fromUint8List(await File(chemin).readAsBytes());
      final descripteur = await ui.ImageDescriptor.encoded(tampon);
      final petitCote = min(descripteur.width, descripteur.height);
      final codec = await descripteur.instantiateCodec(
        targetWidth: min(_largeur, descripteur.width),
      );
      final image = (await codec.getNextFrame()).image;
      final octets = (await image.toByteData())!;
      final gris = _enGris(octets);
      final (clarte, nettete) = mesurer(gris, image.width);
      image.dispose();
      return ExamenDePhoto(petitCote: petitCote, clarte: clarte, nettete: nettete);
    } on Exception {
      return null;
    }
  }

  static Uint8List _enGris(ByteData rgba) {
    final octets = rgba.buffer.asUint8List();
    return Uint8List.fromList([
      for (var i = 0; i < octets.length; i += 4)
        (octets[i] * 299 + octets[i + 1] * 587 + octets[i + 2] * 114) ~/ 1000,
    ]);
  }

  /// La clarté est celle du papier : neuf pixels sur dix sont plus sombres que lui ou comme lui.
  /// Pour la netteté, on compare les bords les plus raides au contraste de l'image : l'encre
  /// d'une photo nette passe du noir au blanc en un ou deux pixels.
  static (double, double) mesurer(Uint8List gris, int largeur) {
    final tri = Uint8List.fromList(gris)..sort();
    final papier = tri[tri.length * 9 ~/ 10];
    final encre = tri[tri.length ~/ 200];
    final pentes = Uint8List(gris.length);
    for (var i = 1; i < gris.length; i++) {
      if (i % largeur == 0 || i < largeur) continue;
      pentes[i] = max((gris[i] - gris[i - 1]).abs(), (gris[i] - gris[i - largeur]).abs());
    }
    pentes.sort();
    final raide = pentes[pentes.length * 995 ~/ 1000];
    final contraste = max(24, papier - encre);
    return (papier / 255, min(1, raide / contraste));
  }
}
