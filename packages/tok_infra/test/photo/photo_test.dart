import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domain/tok_domain.dart';
import 'package:tok_infra/tok_infra.dart';

/// Un petit serveur sur cette machine. Les tests Flutter coupent le réseau, sauf si on le rend.
Future<T> withNetwork<T>(Future<T> Function() test) =>
    HttpOverrides.runWithHttpOverrides(test, _Network());

class _Network extends HttpOverrides {}

const trialImages = 'test/photo/images';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('tok'));
  tearDown(() => tmp.deleteSync(recursive: true));

  final reader = Platform.isWindows ? 'lecteur.exe' : 'lecteur';
  final archive = Uint8List.fromList(
    ZipEncoder().encode(
      Archive()
        ..addFile(ArchiveFile.string(reader, 'programme'))
        ..addFile(ArchiveFile.string('modeles/un.onnx', 'x' * 100000)),
    ),
  );

  String card(String address, {String? checksum}) => jsonEncode({
    'version': 1,
    'adresse': address,
    'taille': archive.length,
    'sha256': checksum ?? '${sha256.convert(archive)}',
  });

  test('PHO-01 PHO-02 le module se télécharge une fois, puis reste sans connexion', () async {
    await withNetwork(() async {
      var requests = 0;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((r) {
        requests++;
        r.response.add(archive);
        r.response.close();
      });
      final address = 'http://localhost:${server.port}/module.zip';
      final module = DownloadedPhotoModule(tmp.path, card(address));
      // Rien ne part tant qu'on n'a pas dit oui.
      expect((module.installed, module.published, module.size), (false, true, archive.length));
      expect(requests, 0);
      final download = module.download();
      final progresses = download.progress.toList();
      expect(await download.end, isNull);
      expect((await progresses).last, 1);
      expect(requests, 1);
      await server.close(force: true);

      // L'app redémarre sans réseau : le module est là.
      final after = DownloadedPhotoModule(tmp.path, card(address));
      expect(after.installed, isTrue);
      expect(File(after.command.single).readAsStringSync(), 'programme');
      expect(Directory('${tmp.path}/module-photo').listSync(), hasLength(1));
      expect((await after.download().end), DownloadFailure.network);
      expect(after.installed, isTrue);
    });
  });

  test('PHO-01 un téléchargement abîmé, annulé ou refusé ne laisse rien', () async {
    await withNetwork(() async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((r) async {
        if (r.uri.path == '/absent') r.response.statusCode = 404;
        for (var i = 0; i < 20 && r.uri.path == '/lent'; i++) {
          r.response.add(Uint8List(1000));
          await r.response.flush();
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        r.response.add(archive);
        await r.response.close();
      });
      final base = 'http://localhost:${server.port}';
      Future<DownloadFailure?> attempt(String f, {bool cancel = false}) {
        final t = DownloadedPhotoModule(tmp.path, f).download();
        if (cancel) t.cancel();
        return t.end;
      }

      expect(await attempt(card('$base/m', checksum: 'faux')), DownloadFailure.damaged);
      expect(await attempt(card('$base/absent')), DownloadFailure.network);
      expect(await attempt(card('$base/lent'), cancel: true), DownloadFailure.cancelled);
      expect(Directory('${tmp.path}/module-photo').listSync(), isEmpty);
      await server.close(force: true);
    });
  });

  test('PHO-01 la vraie fiche se lit, et sa taille est celle d’une vraie archive', () {
    final real = File('../../app/assets/module_photo.json').readAsStringSync();
    final module = DownloadedPhotoModule(tmp.path, real);
    expect(module.size, greaterThan(100 * 1000 * 1000));
    expect((jsonDecode(real) as Map)['sha256'], hasLength(64));
  });

  test('PHO-04 une photo nette passe ; petite, sombre ou floue, non', () async {
    const examiner = UiExaminer();
    Future<PhotoFlaw?> flaw(String name) async =>
        (await examiner.examine('$trialImages/$name'))?.flaw;
    expect(await flaw('nette.jpg'), isNull);
    expect(await flaw('photo.jpg'), isNull);
    expect(await flaw('petite.jpg'), PhotoFlaw.tooSmall);
    expect(await flaw('sombre.jpg'), PhotoFlaw.tooDark);
    expect(await flaw('floue.jpg'), PhotoFlaw.blurry);
    final fake = File('${tmp.path}/x.jpg')..writeAsStringSync('bonjour');
    expect(await examiner.examine(fake.path), isNull);
  });
}
