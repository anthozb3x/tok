import '../review/checkup.dart';
import 'import.dart';

/// Où en est l'atelier : `dessin`, 3 sur 8.
typedef StageProgress = ({String stage, int done, int total});

/// Un travail de l'atelier en cours.
abstract interface class Job {
  Stream<StageProgress> get stageProgress;

  /// `null` quand tout s'est bien passé. Ne lève jamais d'exception.
  Future<ImportFailure?> get end;

  /// [fin] donne alors [RaisonEchec.annule], sans rien laisser derrière.
  void cancel();
}

/// L'outil qui prépare les morceaux, hors de l'app.
abstract interface class Atelier {
  Job import(String file, {required String to, bool replace = false});
  Job redraw(String folder);

  /// Lit des photos avec le module photo, lancé par [lecteur].
  Job readPhotos(List<String> photos, {required String to, required List<String> reader});
  Job correct(String folder, {required int measure, required List<Correction> gestures});

  /// Annule la dernière correction.
  Job cancel(String folder);
}
