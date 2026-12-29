import 'package:meta/meta.dart';

/// Ce qui ne va pas sur une photo, vu avant de la lire.
enum DefautDePhoto {
  abimee('illisible', 'Le fichier est abîmé'),
  tropPetite('trop petite', 'L’image est trop petite'),
  tropSombre('trop sombre', 'Il n’y a pas assez de lumière'),
  floue('floue', 'L’image est floue');

  const DefautDePhoto(this.court, this.raison);

  /// Après « Page 3, ».
  final String court;
  final String raison;
}

/// Les mesures d'une photo.
@immutable
class ExamenDePhoto {
  const ExamenDePhoto({required this.petitCote, required this.clarte, required this.nettete});

  /// En pixels.
  final int petitCote;

  /// La lumière du papier, de 0 à 1 : la partie la plus claire de l'image compte, pas l'encre.
  final double clarte;

  /// La force des bords, de 0 à 1. Une image floue n'a que des dégradés.
  final double nettete;

  static const petitCoteMin = 700;
  static const clarteMin = 0.45;
  static const netteteMin = 0.25;

  DefautDePhoto? get defaut => petitCote < petitCoteMin
      ? DefautDePhoto.tropPetite
      : clarte < clarteMin
      ? DefautDePhoto.tropSombre
      : nettete < netteteMin
      ? DefautDePhoto.floue
      : null;
}

/// Regarde une image sans la lire.
abstract interface class ExaminateurDePhotos {
  /// `null` si le fichier n'est pas une image.
  Future<ExamenDePhoto?> examiner(String chemin);
}

enum EchecModule {
  reseau('Le téléchargement s’est arrêté. Vérifie ta connexion et recommence.'),
  abime('Le fichier reçu est abîmé. Recommence le téléchargement.'),
  disque('Je n’ai pas pu écrire le module. Il manque peut-être de la place sur ton disque.'),
  annule('');

  const EchecModule(this.message);
  final String message;
}

/// Un téléchargement en cours.
abstract interface class Telechargement {
  /// De 0 à 1.
  Stream<double> get avancee;

  /// `null` quand le module est prêt.
  Future<EchecModule?> get fin;
  void annuler();
}

/// Le module qui lit les photos. Il est lourd : on le télécharge à la première photo,
/// après avoir demandé. Ensuite, il marche sans connexion.
abstract interface class ModulePhoto {
  bool get installe;

  /// Faux tant que personne n'a publié le module.
  bool get publie;

  /// En octets.
  int get taille;
  Telechargement telecharger();

  /// Ce que l'atelier doit lancer.
  List<String> get commande;
}
