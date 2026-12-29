import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:tok_domain/tok_domain.dart';

import '../download/verified_download.dart';

/// Le module photo, téléchargé dans le dossier des données. [fiche] est `module_photo.json` :
/// version, adresse, taille et empreinte de l'archive.
class DownloadedPhotoModule implements PhotoModule {
  DownloadedPhotoModule(this._data, String card, {String? address, HttpClient? client})
    : _client = client ?? HttpClient() {
    if (jsonDecode(card) case {
      'version': final int version,
      'adresse': final String writtenAddress,
      'taille': final int size,
      'sha256': final String checksum,
    }) {
      _version = version;
      _address = address ?? writtenAddress;
      this.size = size;
      _checksum = checksum;
    } else {
      throw const FormatException('module_photo.json abîmé');
    }
  }

  final String _data;
  final HttpClient _client;
  late final int _version;
  late final String _address;
  late final String _checksum;

  @override
  late final int size;

  Directory get _folder => Directory(p.join(_data, 'module-photo', 'v$_version'));
  String get _reader => p.join(_folder.path, Platform.isWindows ? 'lecteur.exe' : 'lecteur');

  @override
  bool get installed => File(_reader).existsSync();
  @override
  bool get published => _address.isNotEmpty;
  @override
  List<String> get command => [_reader];

  @override
  Download download() => VerifiedDownload(
    client: _client,
    address: _address,
    size: size,
    checksum: _checksum,
    partial: File(p.join(_folder.parent.path, 'module.zip.partiel')),
    lay: _unpack,
  );

  Future<void> _unpack(File archive) async {
    final staging = Directory('${_folder.path}.chantier');
    try {
      if (staging.existsSync()) await staging.delete(recursive: true);
      await extractFileToDisk(archive.path, staging.path);
      if (!Platform.isWindows) await Process.run('chmod', ['-R', 'u+x', staging.path]);
      // Le dossier ne prend son nom qu'une fois complet.
      await staging.rename(_folder.path);
    } finally {
      if (staging.existsSync()) staging.deleteSync(recursive: true);
    }
  }
}
