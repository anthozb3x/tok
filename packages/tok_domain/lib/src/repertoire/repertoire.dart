import 'package:meta/meta.dart';

import '../review/checkup.dart';
import '../sheet/atelier.dart';
import '../sheet/import.dart';
import '../sheet/piece.dart';

/// Le nom du dossier d'un morceau : il ne change jamais.
extension type const PieceId(String value) {}

/// Ce que le répertoire montre d'un morceau, sans ouvrir sa partition.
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

  /// Les mesures à vérifier.
  final int doubts;

  /// Il a été lu sur des photos.
  final bool onPaper;
}

/// Les dessins de Verovio, un par passage. Vides pour un fichier MIDI.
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

  /// Les chemins des photos d'origine, dans l'ordre des pages.
  final List<String> photos;

  /// Il y a une correction à annuler.
  final bool corrected;

  /// Un fichier MIDI n'a pas de partition à corriger.
  bool get correctable => !drawings.absent;

  /// La photo où se trouve une mesure, ou `null`.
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

/// Un import en cours. À la fin, [resultat] dit quel morceau a été ajouté.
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

/// Les morceaux de l'utilisateur.
abstract interface class PieceRepository {
  /// Par ordre alphabétique. Un dossier abîmé est ignoré.
  Future<List<PieceCard>> list();

  /// `null` si le morceau n'est plus là ou ne se lit pas.
  Future<OpenedPiece?> open(PieceId id);

  /// Le morceau déjà fait à partir de ce fichier, s'il existe.
  Future<PieceCard?> alreadyThere(String file);
  ImportRunning add(String file, {PieceId? replaced});

  /// Lit des photos, dans l'ordre des pages. [lecteur] lance le module photo.
  ImportRunning addPhotos(List<String> photos, {required List<String> reader});
  Future<void> rename(PieceId id, {required String title, required String composer});
  Future<void> delete(PieceId id);

  Future<void> keepCheckup(PieceId id, Checkup checkup);

  /// `null` si la correction est faite. Sinon, rien n'a changé.
  Future<ImportFailure?> correct(
    PieceId id, {
    required int measure,
    required List<Correction> gestures,
  });
  Future<ImportFailure?> undoCorrection(PieceId id);

  /// Pose les morceaux livrés avec l'app : la première fois, ou [encore] si on le demande.
  Future<void> installExamples({bool still = false});

  /// Le dossier des données, à montrer à l'utilisateur.
  String get folder;
}

/// Demande un fichier à l'utilisateur.
abstract interface class FilesPicker {
  /// `null` s'il change d'avis. [extensions] sans le point.
  Future<String?> choose({required String what, required List<String> extensions});
}

/// Ouvre un dossier ou une adresse dans une autre app.
abstract interface class Opener {
  Future<void> folder(String path);
  Future<void> address(String url);
}
