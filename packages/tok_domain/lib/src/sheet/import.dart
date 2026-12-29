import 'package:meta/meta.dart';

import 'piece.dart';

/// What reading a file gives: a piece, or a clear reason.
sealed class ImportResult {
  const ImportResult();
}

final class ImportSucceeded extends ImportResult {
  const ImportSucceeded(this.piece);
  final Piece piece;
}

enum FailureReason {
  unreadable('I can’t read this file. It may be damaged.'),
  empty('This file is empty.'),
  noNote('I found no notes in this file.'),
  unknownFormat('I don’t know this format. Try a .musicxml, a .mxl or a .mid.'),
  alreadyExists('This piece is already in your repertoire.'),
  cancelled('The import was cancelled.'),
  atelierMissing('Tok’s atelier does not start. Reinstall the app.'),
  unreadablePhoto(
    'The photo is too blurry. Lay the sheet flat, without shadows, and take it again.',
  ),
  photoModuleMissing('The photo module does not start. You may need to download it again.'),
  drawing('I couldn’t draw this sheet music.');

  const FailureReason(this.message);

  /// A sentence, for the user.
  final String message;
}

@immutable
final class ImportFailure extends ImportResult {
  const ImportFailure(this.reason, [this.detail = '']);

  final FailureReason reason;

  /// To understand the breakdown, never shown.
  final String detail;

  String get message => reason.message;

  @override
  String toString() => 'ImportFailure(${reason.name}, $detail)';
}

/// Reads a score file. Never throws.
abstract interface class SheetReader {
  ImportResult read(List<int> octets, String fileName);
}
