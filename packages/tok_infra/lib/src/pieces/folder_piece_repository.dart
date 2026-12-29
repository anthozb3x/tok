import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:tok_domain/tok_domain.dart';

import '../files/json_file.dart';
import 'review_json.dart';
import 'piece_json.dart';

/// Les fichiers d'un morceau livré avec l'app, par chemin dans son dossier.
typedef Example = Future<Map<String, List<int>>> Function();

/// Un dossier par morceau, dans `morceaux/`, tel que l'atelier les écrit.
class FolderPieceRepository implements PieceRepository {
  FolderPieceRepository(this._data, this._atelier, {this.examples = const {}});

  final String _data;
  final Atelier _atelier;
  final Map<String, Example> examples;

  /// Ce que Tok sait de l'origine d'un morceau, à côté des fichiers de l'atelier.
  static const _origin = 'origine.json';
  static const _review = 'controle.json';

  @override
  String get folder => _data;
  String get _root => p.join(_data, 'morceaux');
  String _path(PieceId id, [String file = '']) => p.normalize(p.join(_root, id.value, file));

  @override
  Future<List<PieceCard>> list() async {
    final root = Directory(_root);
    if (!root.existsSync()) return const [];
    final cards = <PieceCard>[];
    await for (final d in root.list()) {
      final name = p.basename(d.path);
      if (d is! Directory || name.startsWith('.')) continue;
      final card = await _card(PieceId(name));
      if (card != null) cards.add(card);
    }
    return cards..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  }

  Future<ParsedPiece?> _read(PieceId id) async {
    try {
      return readPieceJson(await File(_path(id, 'morceau.json')).readAsString());
    } on IOException {
      return null;
    } on FormatException {
      return null;
      // Une valeur impossible dans le fichier, comme une hauteur de 200.
      // ignore: avoid_catching_errors
    } on ArgumentError {
      return null;
    }
  }

  Future<PieceCard?> _card(PieceId id) async {
    final piece = (await _read(id))?.piece;
    if (piece == null) return null;
    return PieceCard(
      id: id,
      title: piece.title,
      composer: piece.composer,
      measures: piece.measures.length,
      passages: piece.passages.length,
      hands: piece.hands.length,
      doubts: (await _checkup(id)).toVerify.length,
      onPaper: _files(id, 'photos').isNotEmpty,
    );
  }

  @override
  Future<OpenedPiece?> open(PieceId id) async {
    final read = await _read(id);
    if (read == null) return null;
    Future<List<String>> drawings(String kind) => Future.wait([
      for (final passage in read.piece.passages)
        File(_path(id, p.join(kind, '${passage.number.toString().padLeft(2, '0')}.svg')))
            .readAsString(),
    ]);
    var drawn = const PieceDrawings();
    try {
      if (read.drawings) {
        drawn = PieceDrawings(ribbons: await drawings('ruban'), pages: await drawings('passages'));
      }
    } on IOException {
      // Un dessin manque : on peut jouer quand même.
    }
    return OpenedPiece(
      id: id,
      piece: read.piece,
      drawings: drawn,
      checkup: await _checkup(id),
      photos: _files(id, 'photos'),
      corrected: _files(id, 'avant').isNotEmpty,
    );
  }

  List<String> _files(PieceId id, String subfolder) {
    final d = Directory(_path(id, subfolder));
    if (!d.existsSync()) return const [];
    return [for (final f in d.listSync().whereType<File>()) f.path]..sort();
  }

  Future<Checkup> _checkup(PieceId id) async {
    try {
      return readReviewJson(await JsonFile(_path(id, _review)).read());
    } on FormatException {
      return const Checkup();
    }
  }

  @override
  Future<void> keepCheckup(PieceId id, Checkup checkup) =>
      JsonFile(_path(id, _review)).write(writeReviewJson(checkup));

  @override
  Future<ImportFailure?> correct(
    PieceId id, {
    required int measure,
    required List<Correction> gestures,
  }) => _atelier.correct(_path(id), measure: measure, gestures: gestures).end;

  @override
  Future<ImportFailure?> undoCorrection(PieceId id) => _atelier.cancel(_path(id)).end;

  @override
  Future<PieceCard?> alreadyThere(String file) async {
    final sameName = await _card(PieceId(folderName(file)));
    if (sameName != null) return sameName;
    final checksum = await _checksum(file);
    if (checksum == null) return null;
    for (final card in await list()) {
      try {
        final origin = await JsonFile(_path(card.id, _origin)).read();
        if (origin case {'empreinte': final String e} when e == checksum) return card;
      } on FormatException {
        continue;
      }
    }
    return null;
  }

  Future<String?> _checksum(String file) async {
    try {
      return '${sha256.convert(await File(file).readAsBytes())}';
    } on IOException {
      return null;
    }
  }

  /// Un nom de dossier simple, tiré du nom du fichier : « Für Élise.mxl » donne `fur-elise`.
  static String folderName(String file) {
    const using = 'àâäãáçéèêëíìîïñóòôöõúùûüýÿ';
    const sans = 'aaaaaceeeeiiiinooooouuuuyy';
    final name = p.basenameWithoutExtension(file).toLowerCase();
    final simple = name
        .split('')
        .map((c) => using.contains(c) ? sans[using.indexOf(c)] : c)
        .join()
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return simple.isEmpty ? 'morceau' : simple;
  }

  PieceId _free(String file) {
    final base = folderName(file);
    var id = PieceId(base);
    for (var i = 2; Directory(_path(id)).existsSync(); i++) {
      id = PieceId('$base-$i');
    }
    return id;
  }

  @override
  ImportRunning add(String file, {PieceId? replaced}) {
    final id = replaced ?? _free(file);
    Directory(_root).createSync(recursive: true);
    final job = _atelier.import(file, to: _path(id), replace: replaced != null);
    return ImportRunning(job: job, result: _conclude(id, file, job));
  }

  @override
  ImportRunning addPhotos(List<String> photos, {required List<String> reader}) {
    final id = _free('partition');
    Directory(_root).createSync(recursive: true);
    final job = _atelier.readPhotos(photos, to: _path(id), reader: reader);
    return ImportRunning(job: job, result: _conclude(id, photos.first, job));
  }

  Future<AdditionResult> _conclude(PieceId id, String file, Job job) async {
    final failure = await job.end;
    if (failure != null) return AdditionFailed(failure);
    final checksum = await _checksum(file);
    await JsonFile(_path(id, _origin))
        .write({'version': 1, 'fichier': p.basename(file), 'empreinte': checksum});
    final card = await _card(id);
    return card == null
        ? const AdditionFailed(ImportFailure(FailureReason.unreadable))
        : PieceAdded(card);
  }

  @override
  Future<void> rename(PieceId id, {required String title, required String composer}) async {
    final file = JsonFile(_path(id, 'morceau.json'));
    if (await file.read() case final Map<String, dynamic> content) {
      await file.write({...content, 'titre': title, 'compositeur': composer});
    }
  }

  @override
  Future<void> delete(PieceId id) async {
    final d = Directory(_path(id));
    if (d.existsSync()) await d.delete(recursive: true);
  }

  @override
  Future<void> installExamples({bool still = false}) async {
    final mark = File(p.join(_root, '.exemples'));
    if (mark.existsSync() && !still) return;
    for (final MapEntry(key: name, value: example) in examples.entries) {
      for (final MapEntry(key: path, value: octets) in (await example()).entries) {
        final file = File(_path(PieceId(name), path));
        await file.create(recursive: true);
        await file.writeAsBytes(octets);
      }
    }
    await mark.create(recursive: true);
    await mark.writeAsString(jsonEncode(examples.keys.toList()));
  }
}
