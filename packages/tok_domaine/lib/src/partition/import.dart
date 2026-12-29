import 'package:meta/meta.dart';

import 'morceau.dart';

/// Ce que donne la lecture d'un fichier : un morceau, ou une raison claire.
sealed class ResultatImport {
  const ResultatImport();
}

final class ImportReussi extends ResultatImport {
  const ImportReussi(this.morceau);
  final Morceau morceau;
}

enum RaisonEchec {
  illisible('Je n’arrive pas à lire ce fichier. Il est peut-être abîmé.'),
  vide('Ce fichier est vide.'),
  sansNote('Je n’ai trouvé aucune note dans ce fichier.'),
  formatInconnu('Je ne connais pas ce format. Essaie un .musicxml, un .mxl ou un .mid.'),
  existeDeja('Ce morceau est déjà dans ton répertoire.'),
  annule('L’import est annulé.'),
  atelierAbsent('L’atelier de Tok ne démarre pas. Réinstalle l’app.'),
  photoIllisible('La photo est trop floue. Pose la feuille à plat, sans ombre, et reprends-la.'),
  modulePhotoAbsent('Le module photo ne démarre pas. Il faut peut-être le télécharger de nouveau.'),
  dessin('Je n’ai pas réussi à dessiner cette partition.');

  const RaisonEchec(this.message);

  /// Une phrase, pour l'utilisateur.
  final String message;
}

@immutable
final class EchecImport extends ResultatImport {
  const EchecImport(this.raison, [this.detail = '']);

  final RaisonEchec raison;

  /// Pour comprendre la panne, jamais montré.
  final String detail;

  String get message => raison.message;

  @override
  String toString() => 'EchecImport(${raison.name}, $detail)';
}

/// Lit un fichier de partition. Ne lève jamais d'exception.
abstract interface class LecteurPartition {
  ResultatImport lire(List<int> octets, String nomFichier);
}
