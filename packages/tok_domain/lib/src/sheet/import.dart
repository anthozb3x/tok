import 'package:meta/meta.dart';

import 'piece.dart';

/// Ce que donne la lecture d'un fichier : un morceau, ou une raison claire.
sealed class ImportResult {
  const ImportResult();
}

final class ImportSucceeded extends ImportResult {
  const ImportSucceeded(this.piece);
  final Piece piece;
}

enum FailureReason {
  unreadable('Je n’arrive pas à lire ce fichier. Il est peut-être abîmé.'),
  empty('Ce fichier est vide.'),
  noNote('Je n’ai trouvé aucune note dans ce fichier.'),
  unknownFormat('Je ne connais pas ce format. Essaie un .musicxml, un .mxl ou un .mid.'),
  alreadyExists('Ce morceau est déjà dans ton répertoire.'),
  cancelled('L’import est annulé.'),
  atelierMissing('L’atelier de Tok ne démarre pas. Réinstalle l’app.'),
  unreadablePhoto('La photo est trop floue. Pose la feuille à plat, sans ombre, et reprends-la.'),
  photoModuleMissing(
    'Le module photo ne démarre pas. Il faut peut-être le télécharger de nouveau.',
  ),
  drawing('Je n’ai pas réussi à dessiner cette partition.');

  const FailureReason(this.message);

  /// Une phrase, pour l'utilisateur.
  final String message;
}

@immutable
final class ImportFailure extends ImportResult {
  const ImportFailure(this.reason, [this.detail = '']);

  final FailureReason reason;

  /// Pour comprendre la panne, jamais montré.
  final String detail;

  String get message => reason.message;

  @override
  String toString() => 'EchecImport(${reason.name}, $detail)';
}

/// Lit un fichier de partition. Ne lève jamais d'exception.
abstract interface class SheetReader {
  ImportResult read(List<int> octets, String fileName);
}
