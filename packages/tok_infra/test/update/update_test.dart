import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domain/tok_domain.dart';
import 'package:tok_infra/tok_infra.dart';

void main() {
  late Directory tmp;
  late HttpServer server;
  late String base;
  late Object? release;
  var closed = false;
  // Un faux installeur, qui note ce qu'on lui demande.
  final installer = utf8.encode('#!/bin/sh\necho "\$@" > "\$(dirname "\$0")/../options"\n');

  setUp(() async {
    closed = false;
    tmp = Directory.systemTemp.createTempSync('tok');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    base = 'http://localhost:${server.port}';
    server.listen((r) async {
      if (r.uri.path == '/latest') {
        if (release == null) r.response.statusCode = 404;
        r.response.write(release is String ? release : jsonEncode(release));
      } else {
        r.response.add(installer);
      }
      await r.response.close();
    });
  });
  tearDown(() async {
    await server.close(force: true);
    tmp.deleteSync(recursive: true);
  });

  Map<String, Object?> publish(String version, {String? checksum, String? address}) => {
    'tag_name': 'v$version',
    'assets': [
      {'name': 'notes.txt', 'browser_download_url': '$base/f/notes.txt', 'size': 1, 'digest': null},
      {
        'name': 'Tok-$version.exe',
        'browser_download_url': address ?? '$base/f/Tok-$version.exe',
        'size': installer.length,
        'digest': 'sha256:${checksum ?? sha256.convert(installer)}',
      },
    ],
  };

  Future<T> using<T>(Future<T> Function(GithubUpdater update) body) =>
      HttpOverrides.runWithHttpOverrides(
        () => body(
          GithubUpdater(
            tmp.path,
            const Version(0, 2, 0),
            last: '$base/latest',
            files: '$base/f/',
            quit: () => closed = true,
          ),
        ),
        _RealNetwork(),
      );

  test(
    'MAJ-01 hors ligne ou avec une réponse inattendue, rien',
    () => using((update) async {
      for (final response in [
        null,
        'pas du json',
        <Object?>[],
        {'tag_name': 3},
        publish('essai'),
      ]) {
        release = response;
        expect(await update.search(), isNull, reason: '$response');
      }
      await server.close(force: true);
      expect(await update.search(), isNull);
    }),
  );

  test(
    'MAJ-02 seule une version plus récente compte',
    () => using((update) async {
      for (final (version, expected) in [('0.1.9', false), ('0.2.0', false), ('0.10.0', true)]) {
        release = publish(version);
        expect((await update.search())?.version.toString(), expected ? version : null);
      }
    }),
  );

  test(
    'MAJ-04 un installeur venu d’ailleurs ou sans empreinte est refusé',
    () => using((update) async {
      release = publish('0.3.0', address: 'https://ailleurs.exemple/Tok-0.3.0.exe');
      expect(await update.search(), isNull);
      release = publish('0.3.0', checksum: 'courte');
      expect(await update.search(), isNull);
    }),
  );

  test(
    'MAJ-04 un installeur abîmé est effacé',
    () => using((update) async {
      release = publish('0.3.0', checksum: '0' * 64);
      final newVersion = (await update.search())!;
      expect(await update.download(newVersion).end, DownloadFailure.damaged);
      expect(Directory('${tmp.path}/mise-a-jour').listSync(), isEmpty);
      expect(await update.install(newVersion), isFalse);
      expect(closed, isFalse);
    }),
  );

  test(
    'MAJ-05 l’installeur part en silence, Tok se ferme, puis tout est rangé',
    () => using((update) async {
      release = publish('0.3.0');
      final newVersion = (await update.search())!;
      expect(await update.download(newVersion).end, isNull);
      final received = File('${tmp.path}/mise-a-jour/Tok-0.3.0.exe');
      expect(received.readAsBytesSync(), installer);
      if (!Platform.isWindows) Process.runSync('chmod', ['u+x', received.path]);
      expect(await update.install(newVersion), isTrue);
      expect(closed, isTrue);
      final options = File('${tmp.path}/options');
      for (var i = 0; i < 100 && !(options.existsSync() && options.lengthSync() > 0); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(options.readAsStringSync().trim(), GithubUpdater.installerOptions.join(' '));

      await update.search();
      expect(received.existsSync(), isFalse);
    }),
  );
}

/// Les tests de Flutter coupent le réseau. Ici, on parle à un serveur local.
class _RealNetwork extends HttpOverrides {}
