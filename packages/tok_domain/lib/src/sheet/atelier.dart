import '../review/checkup.dart';
import 'import.dart';

/// Where the atelier stands: `dessin`, 3 of 8.
typedef StageProgress = ({String stage, int done, int total});

/// A job of the atelier in progress.
abstract interface class Job {
  Stream<StageProgress> get stageProgress;

  /// `null` when all went well. Never throws.
  Future<ImportFailure?> get end;

  /// [end] then gives [FailureReason.cancelled], leaving nothing behind.
  void cancel();
}

/// The tool that prepares the pieces, outside the app.
abstract interface class Atelier {
  Job import(String file, {required String to, bool replace = false});
  Job redraw(String folder);

  /// Reads photos with the photo module, launched by [reader].
  Job readPhotos(List<String> photos, {required String to, required List<String> reader});
  Job correct(String folder, {required int measure, required List<Correction> gestures});

  /// Undoes the last correction.
  Job cancel(String folder);
}
