import 'package:meta/meta.dart';

import '../controle/relecture.dart';
import '../partition/atelier.dart';
import '../partition/import.dart';
import '../partition/morceau.dart';

/// Le nom du dossier d'un morceau : il ne change jamais.
extension type const IdMorceau(String valeur) {}

/// Ce que le répertoire montre d'un morceau, sans ouvrir sa partition.
@immutable
class FicheMorceau {
  const FicheMorceau({
    required this.id,
    required this.titre,
    required this.compositeur,
    required this.mesures,
    required this.passages,
    required this.mains,
    this.doutes = 0,
    this.surPapier = false,
  });

  final IdMorceau id;
  final String titre;
  final String compositeur;
  final int mesures;
  final int passages;
  final int mains;

  /// Les mesures à vérifier.
  final int doutes;

  /// Il a été lu sur des photos.
  final bool surPapier;
}

/// Les dessins de Verovio, un par passage. Vides pour un fichier MIDI.
@immutable
class DessinsDuMorceau {
  const DessinsDuMorceau({this.rubans = const [], this.pages = const []});
  final List<String> rubans;
  final List<String> pages;

  bool get absents => rubans.isEmpty;
}

@immutable
class MorceauOuvert {
  const MorceauOuvert({
    required this.id,
    required this.morceau,
    required this.dessins,
    this.relecture = const Relecture(),
    this.photos = const [],
    this.corrige = false,
  });
  final IdMorceau id;
  final Morceau morceau;
  final DessinsDuMorceau dessins;
  final Relecture relecture;

  /// Les chemins des photos d'origine, dans l'ordre des pages.
  final List<String> photos;

  /// Il y a une correction à annuler.
  final bool corrige;

  /// Un fichier MIDI n'a pas de partition à corriger.
  bool get corrigible => !dessins.absents;

  /// La photo où se trouve une mesure, ou `null`.
  String? photoDe(int mesure) => photos.elementAtOrNull(relecture.pageDe(mesure));

  MorceauOuvert avecRelecture(Relecture relecture) => MorceauOuvert(
    id: id,
    morceau: morceau,
    dessins: dessins,
    relecture: relecture,
    photos: photos,
    corrige: corrige,
  );
}

/// Un import en cours. À la fin, [resultat] dit quel morceau a été ajouté.
class ImportEnCours {
  const ImportEnCours({required this.travail, required this.resultat});
  final Travail travail;
  final Future<ResultatAjout> resultat;
}

sealed class ResultatAjout {
  const ResultatAjout();
}

final class MorceauAjoute extends ResultatAjout {
  const MorceauAjoute(this.fiche);
  final FicheMorceau fiche;
}

final class AjoutEchoue extends ResultatAjout {
  const AjoutEchoue(this.echec);
  final EchecImport echec;
}

/// Les morceaux de l'utilisateur.
abstract interface class DepotMorceaux {
  /// Par ordre alphabétique. Un dossier abîmé est ignoré.
  Future<List<FicheMorceau>> lister();

  /// `null` si le morceau n'est plus là ou ne se lit pas.
  Future<MorceauOuvert?> ouvrir(IdMorceau id);

  /// Le morceau déjà fait à partir de ce fichier, s'il existe.
  Future<FicheMorceau?> dejaLa(String fichier);
  ImportEnCours ajouter(String fichier, {IdMorceau? remplace});

  /// Lit des photos, dans l'ordre des pages. [lecteur] lance le module photo.
  ImportEnCours ajouterPhotos(List<String> photos, {required List<String> lecteur});
  Future<void> renommer(IdMorceau id, {required String titre, required String compositeur});
  Future<void> supprimer(IdMorceau id);

  Future<void> garderRelecture(IdMorceau id, Relecture relecture);

  /// `null` si la correction est faite. Sinon, rien n'a changé.
  Future<EchecImport?> corriger(
    IdMorceau id, {
    required int mesure,
    required List<Correction> gestes,
  });
  Future<EchecImport?> annulerCorrection(IdMorceau id);

  /// Pose les morceaux livrés avec l'app : la première fois, ou [encore] si on le demande.
  Future<void> installerExemples({bool encore = false});

  /// Le dossier des données, à montrer à l'utilisateur.
  String get dossier;
}

/// Demande un fichier à l'utilisateur.
abstract interface class SelecteurDeFichiers {
  /// `null` s'il change d'avis. [extensions] sans le point.
  Future<String?> choisir({required String quoi, required List<String> extensions});
}

/// Ouvre un dossier ou une adresse dans une autre app.
abstract interface class Ouvreur {
  Future<void> dossier(String chemin);
  Future<void> adresse(String url);
}
