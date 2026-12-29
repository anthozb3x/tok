import 'package:meta/meta.dart';

import '../review/checkup.dart';
import '../sheet/atelier.dart';
import '../sheet/import.dart';
import '../sheet/piece.dart';

/// The name of a piece's folder: it never changes.
extension type const PieceId(String value) {}

/// What the repertoire shows of a piece, without opening its sheet.
@immutable
class PieceCard {
  const PieceCard({
    required this.id,
    required this.title,
    required this.composer,
    required this.measures,
    required this.passages,
    required this.hands,
    this.doubts = 0,
    this.onPaper = false,
  });

  final PieceId id;
  final String title;
  final String composer;
  final int measures;
  final int passages;
  final int hands;

  /// The measures to check.
  final int doubts;

  /// It was read from photos.
  final bool onPaper;
}

/// Verovio's drawings, one per passage. Empty for a MIDI file.
@immutable
class PieceDrawings {
  const PieceDrawings({this.ribbons = const [], this.pages = const []});
  final List<String> ribbons;
  final List<String> pages;

  bool get absent => ribbons.isEmpty;
}

@immutable
class OpenedPiece {
  const OpenedPiece({
    required this.id,
    required this.piece,
    required this.drawings,
    this.checkup = const Checkup(),
    this.photos = const [],
    this.corrected = false,
  });
  final PieceId id;
  final Piece piece;
  final PieceDrawings drawings;
  final Checkup checkup;

  /// The paths of the original photos, in page order.
  final List<String> photos;

  /// There is a correction to undo.
  final bool corrected;

  /// A MIDI file has no sheet to correct.
  bool get correctable => !drawings.absent;

  /// The photo a measure is on, or `null`.
  String? photoOf(int measure) => photos.elementAtOrNull(checkup.pageOf(measure));

  OpenedPiece withCheckup(Checkup checkup) => OpenedPiece(
    id: id,
    piece: piece,
    drawings: drawings,
    checkup: checkup,
    photos: photos,
    corrected: corrected,
  );
}

/// An import in progress. At the end, [result] tells which piece was added.
class ImportRunning {
  const ImportRunning({required this.job, required this.result});
  final Job job;
  final Future<AdditionResult> result;
}

sealed class AdditionResult {
  const AdditionResult();
}

final class PieceAdded extends AdditionResult {
  const PieceAdded(this.card);
  final PieceCard card;
}

final class AdditionFailed extends AdditionResult {
  const AdditionFailed(this.failure);
  final ImportFailure failure;
}

/// The user's pieces.
abstract interface class PieceRepository {
  /// In alphabetical order. A damaged folder is ignored.
  Future<List<PieceCard>> list();

  /// `null` if the piece is gone or cannot be read.
  Future<OpenedPiece?> open(PieceId id);

  /// The piece already made from this file, if any.
  Future<PieceCard?> alreadyThere(String file);
  ImportRunning add(String file, {PieceId? replaced});

  /// Reads photos, in page order. [reader] launches the photo module.
  ImportRunning addPhotos(List<String> photos, {required List<String> reader});
  Future<void> rename(PieceId id, {required String title, required String composer});
  Future<void> delete(PieceId id);

  Future<void> keepCheckup(PieceId id, Checkup checkup);

  /// `null` if the correction is done. Otherwise, nothing changed.
  Future<ImportFailure?> correct(
    PieceId id, {
    required int measure,
    required List<Correction> gestures,
  });
  Future<ImportFailure?> undoCorrection(PieceId id);

  /// Installs the pieces shipped with the app: the first time, or [still] if asked again.
  Future<void> installExamples({bool still = false});

  /// The data folder, to show the user.
  String get folder;
}

/// Asks the user for a file.
abstract interface class FilesPicker {
  /// `null` if they change their mind. [extensions] without the dot.
  Future<String?> choose({required String what, required List<String> extensions});
}

/// Opens a folder or an address in another app.
abstract interface class Opener {
  Future<void> folder(String path);
  Future<void> address(String url);
}
