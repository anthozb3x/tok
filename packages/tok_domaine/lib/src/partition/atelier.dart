import '../controle/relecture.dart';
import 'import.dart';

/// Où en est l'atelier : `dessin`, 3 sur 8.
typedef Avancement = ({String etape, int fait, int total});

/// Un travail de l'atelier en cours.
abstract interface class Travail {
  Stream<Avancement> get avancement;

  /// `null` quand tout s'est bien passé. Ne lève jamais d'exception.
  Future<EchecImport?> get fin;

  /// [fin] donne alors [RaisonEchec.annule], sans rien laisser derrière.
  void annuler();
}

/// L'outil qui prépare les morceaux, hors de l'app.
abstract interface class Atelier {
  Travail importer(String fichier, {required String vers, bool remplacer = false});
  Travail redessiner(String dossier);

  /// Lit des photos avec le module photo, lancé par [lecteur].
  Travail lirePhotos(List<String> photos, {required String vers, required List<String> lecteur});
  Travail corriger(String dossier, {required int mesure, required List<Correction> gestes});

  /// Annule la dernière correction.
  Travail annuler(String dossier);
}
