import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domaine/tok_domaine.dart';
import 'package:tok_infra/tok_infra.dart';

void main() {
  late Directory tmp;
  late HttpServer serveur;
  late String base;
  late Object? release;
  var fermee = false;
  // Un faux installeur, qui note ce qu'on lui demande.
  final installeur = utf8.encode('#!/bin/sh\necho "\$@" > "\$(dirname "\$0")/../options"\n');

  setUp(() async {
    fermee = false;
    tmp = Directory.systemTemp.createTempSync('tok');
    serveur = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    base = 'http://localhost:${serveur.port}';
    serveur.listen((r) async {
      if (r.uri.path == '/latest') {
        if (release == null) r.response.statusCode = 404;
        r.response.write(release is String ? release : jsonEncode(release));
      } else {
        r.response.add(installeur);
      }
      await r.response.close();
    });
  });
  tearDown(() async {
    await serveur.close(force: true);
    tmp.deleteSync(recursive: true);
  });

  Map<String, Object?> publier(String version, {String? empreinte, String? adresse}) => {
    'tag_name': 'v$version',
    'assets': [
      {'name': 'notes.txt', 'browser_download_url': '$base/f/notes.txt', 'size': 1, 'digest': null},
      {
        'name': 'Tok-$version.exe',
        'browser_download_url': adresse ?? '$base/f/Tok-$version.exe',
        'size': installeur.length,
        'digest': 'sha256:${empreinte ?? sha256.convert(installeur)}',
      },
    ],
  };

  Future<T> avec<T>(Future<T> Function(MiseAJourGithub maj) corps) =>
      HttpOverrides.runWithHttpOverrides(
        () => corps(
          MiseAJourGithub(
            tmp.path,
            const Version(0, 2, 0),
            derniere: '$base/latest',
            fichiers: '$base/f/',
            quitter: () => fermee = true,
          ),
        ),
        _VraiReseau(),
      );

  test(
    'MAJ-01 hors ligne ou avec une réponse inattendue, rien',
    () => avec((maj) async {
      for (final reponse in [
        null,
        'pas du json',
        <Object?>[],
        {'tag_name': 3},
        publier('essai'),
      ]) {
        release = reponse;
        expect(await maj.chercher(), isNull, reason: '$reponse');
      }
      await serveur.close(force: true);
      expect(await maj.chercher(), isNull);
    }),
  );

  test(
    'MAJ-02 seule une version plus récente compte',
    () => avec((maj) async {
      for (final (version, attendue) in [('0.1.9', false), ('0.2.0', false), ('0.10.0', true)]) {
        release = publier(version);
        expect((await maj.chercher())?.version.toString(), attendue ? version : null);
      }
    }),
  );

  test(
    'MAJ-04 un installeur venu d’ailleurs ou sans empreinte est refusé',
    () => avec((maj) async {
      release = publier('0.3.0', adresse: 'https://ailleurs.exemple/Tok-0.3.0.exe');
      expect(await maj.chercher(), isNull);
      release = publier('0.3.0', empreinte: 'courte');
      expect(await maj.chercher(), isNull);
    }),
  );

  test(
    'MAJ-04 un installeur abîmé est effacé',
    () => avec((maj) async {
      release = publier('0.3.0', empreinte: '0' * 64);
      final nouvelle = (await maj.chercher())!;
      expect(await maj.telecharger(nouvelle).fin, EchecTelechargement.abime);
      expect(Directory('${tmp.path}/mise-a-jour').listSync(), isEmpty);
      expect(await maj.installer(nouvelle), isFalse);
      expect(fermee, isFalse);
    }),
  );

  test(
    'MAJ-05 l’installeur part en silence, Tok se ferme, puis tout est rangé',
    () => avec((maj) async {
      release = publier('0.3.0');
      final nouvelle = (await maj.chercher())!;
      expect(await maj.telecharger(nouvelle).fin, isNull);
      final recu = File('${tmp.path}/mise-a-jour/Tok-0.3.0.exe');
      expect(recu.readAsBytesSync(), installeur);
      if (!Platform.isWindows) Process.runSync('chmod', ['u+x', recu.path]);
      expect(await maj.installer(nouvelle), isTrue);
      expect(fermee, isTrue);
      final options = File('${tmp.path}/options');
      for (var i = 0; i < 100 && !(options.existsSync() && options.lengthSync() > 0); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(options.readAsStringSync().trim(), MiseAJourGithub.optionsDeLInstalleur.join(' '));

      await maj.chercher();
      expect(recu.existsSync(), isFalse);
    }),
  );
}

/// Les tests de Flutter coupent le réseau. Ici, on parle à un serveur local.
class _VraiReseau extends HttpOverrides {}
