import '../download/download.dart';

import 'package:meta/meta.dart';

/// What is wrong with a photo, seen before reading it.
enum PhotoFlaw {
  damaged('illisible', 'Le fichier est abîmé'),
  tooSmall('trop petite', 'L’image est trop petite'),
  tooDark('trop sombre', 'Il n’y a pas assez de lumière'),
  blurry('floue', 'L’image est floue');

  const PhotoFlaw(this.short, this.reason);

  /// After "Page 3, ".
  final String short;
  final String reason;
}

/// The measurements of a photo.
@immutable
class PhotoExamination {
  const PhotoExamination({
    required this.shortSide,
    required this.brightness,
    required this.sharpness,
  });

  /// In pixels.
  final int shortSide;

  /// The light of the paper, from 0 to 1: the lightest part of the image counts, not the ink.
  final double brightness;

  /// The strength of the edges, from 0 to 1. A blurry image only has gradients.
  final double sharpness;

  static const minShortSide = 700;
  static const minBrightness = 0.45;
  static const minSharpness = 0.25;

  PhotoFlaw? get flaw => shortSide < minShortSide
      ? PhotoFlaw.tooSmall
      : brightness < minBrightness
      ? PhotoFlaw.tooDark
      : sharpness < minSharpness
      ? PhotoFlaw.blurry
      : null;
}

/// Looks at an image without reading it.
abstract interface class PhotoExaminer {
  /// `null` if the file is not an image.
  Future<PhotoExamination?> examine(String path);
}

/// The module that reads photos. It is heavy: it is downloaded for the first photo, after
/// asking. Then it works offline.
abstract interface class PhotoModule {
  bool get installed;

  /// False as long as nobody has published the module.
  bool get published;

  /// In bytes.
  int get size;
  Download download();

  /// What the atelier must launch.
  List<String> get command;
}
