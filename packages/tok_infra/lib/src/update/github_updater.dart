import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:tok_domain/tok_domain.dart';

import '../download/verified_download.dart';

/// Les versions publiées dans les releases du dépôt GitHub.
class GithubUpdater implements Updater {
  GithubUpdater(
    String data,
    this._current, {
    this.last = 'https://api.github.com/repos/anthozb3x/tok/releases/latest',
    this.files = 'https://github.com/anthozb3x/tok/releases/download/',
    HttpClient? client,
    this._quit = _close,
  }) : _folder = Directory(p.join(data, 'mise-a-jour')),
       _client = client ?? HttpClient();

  static const _timeout = Duration(seconds: 10);

  /// En silence, sans redémarrer Windows. `/relancer` est lu par `tok.iss`.
  static const installerOptions = [
    '/SILENT',
    '/SUPPRESSMSGBOXES',
    '/NORESTART',
    '/CURRENTUSER',
    '/relancer=1',
  ];

  final Version _current;
  final Directory _folder;
  final HttpClient _client;
  final void Function() _quit;

  /// Où demander la dernière version.
  final String last;

  /// Un installeur venu d'ailleurs est refusé.
  final String files;

  static void _close() => exit(0);

  @override
  Future<NewVersion?> search() async {
    try {
      // L'installeur de la dernière fois ne sert plus.
      if (_folder.existsSync()) await _folder.delete(recursive: true);
    } on FileSystemException {
      // Il finit peut-être de se fermer. Ce sera pour la prochaine fois.
    }
    try {
      final request = await _client.getUrl(Uri.parse(last)).timeout(_timeout);
      request.headers
        ..set(HttpHeaders.userAgentHeader, 'Tok')
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final response = await request.close().timeout(_timeout);
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        return null;
      }
      return _read(jsonDecode(await utf8.decodeStream(response).timeout(_timeout)));
    } on Exception {
      // Pas de connexion, ou une réponse qu'on ne comprend pas : Tok marche sans.
      return null;
    }
  }

  NewVersion? _read(Object? release) {
    if (release case {'tag_name': final String name, 'assets': final List<Object?> attachments}) {
      final version = Version.read(name);
      if (version == null || version.compareTo(_current) <= 0) return null;
      for (final attachment in attachments) {
        if (attachment
            case {
              'name': final String file,
              'browser_download_url': final String address,
              'size': final int size,
              'digest': final String checksum,
            }
            when file == 'Tok-$version.exe' && address.startsWith(files)) {
          if (!RegExp(r'^sha256:[0-9a-f]{64}$').hasMatch(checksum)) return null;
          return NewVersion(
            version: version,
            address: address,
            size: size,
            checksum: checksum.substring('sha256:'.length),
          );
        }
      }
    }
    return null;
  }

  File _installer(NewVersion n) => File(p.join(_folder.path, 'Tok-${n.version}.exe'));

  @override
  Download download(NewVersion newVersion) => VerifiedDownload(
    client: _client,
    address: newVersion.address,
    size: newVersion.size,
    checksum: newVersion.checksum,
    partial: File('${_installer(newVersion).path}.partiel'),
    lay: (received) => received.rename(_installer(newVersion).path),
  );

  @override
  Future<bool> install(NewVersion newVersion) async {
    try {
      await Process.start(
        _installer(newVersion).path,
        installerOptions,
        mode: ProcessStartMode.detached,
      );
    } on ProcessException {
      return false;
    }
    _quit();
    return true;
  }
}
