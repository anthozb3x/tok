import '../download/download.dart';

import 'package:meta/meta.dart';

/// Ce qui ne va pas sur une photo, vu avant de la lire.
enum PhotoFlaw {
  damaged('illisible', 'Le fichier est abîmé'),
  tooSmall('trop petite', 'L’image est trop petite'),
  tooDark('trop sombre', 'Il n’y a pas assez de lumière'),
  blurry('floue', 'L’image est floue');

  const PhotoFlaw(this.short, this.reason);

  /// Après « Page 3, ».
  final String short;
  final String reason;
}

/// Les mesures d'une photo.
@immutable
class PhotoExamination {
  const PhotoExamination({
    required this.shortSide,
    required this.brightness,
    required this.sharpness,
  });

  /// En pixels.
  final int shortSide;

  /// La lumière du papier, de 0 à 1 : la partie la plus claire de l'image compte, pas l'encre.
  final double brightness;

  /// La force des bords, de 0 à 1. Une image floue n'a que des dégradés.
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

/// Regarde une image sans la lire.
abstract interface class PhotoExaminer {
  /// `null` si le fichier n'est pas une image.
  Future<PhotoExamination?> examine(String path);
}

/// Le module qui lit les photos. Il est lourd : on le télécharge à la première photo,
/// après avoir demandé. Ensuite, il marche sans connexion.
abstract interface class PhotoModule {
  bool get installed;

  /// Faux tant que personne n'a publié le module.
  bool get published;

  /// En octets.
  int get size;
  Download download();

  /// Ce que l'atelier doit lancer.
  List<String> get command;
}
