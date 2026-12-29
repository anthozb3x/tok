import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domaine/tok_domaine.dart';
import 'package:tok_infra/tok_infra.dart';

/// Un petit serveur sur cette machine. Les tests Flutter coupent le réseau, sauf si on le rend.
Future<T> avecReseau<T>(Future<T> Function() test) =>
    HttpOverrides.runWithHttpOverrides(test, _Reseau());

class _Reseau extends HttpOverrides {}

const imagesDEssai = 'test/photo/images';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('tok'));
  tearDown(() => tmp.deleteSync(recursive: true));

  final lecteur = Platform.isWindows ? 'lecteur.exe' : 'lecteur';
  final archive = Uint8List.fromList(
    ZipEncoder().encode(
      Archive()
        ..addFile(ArchiveFile.string(lecteur, 'programme'))
        ..addFile(ArchiveFile.string('modeles/un.onnx', 'x' * 100000)),
    ),
  );

  String fiche(String adresse, {String? empreinte}) => jsonEncode({
    'version': 1,
    'adresse': adresse,
    'taille': archive.length,
    'sha256': empreinte ?? '${sha256.convert(archive)}',
  });

  test('PHO-01 PHO-02 le module se télécharge une fois, puis reste sans connexion', () async {
    await avecReseau(() async {
      var demandes = 0;
      final serveur = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      serveur.listen((r) {
        demandes++;
        r.response.add(archive);
        r.response.close();
      });
      final adresse = 'http://localhost:${serveur.port}/module.zip';
      final module = ModulePhotoTelecharge(tmp.path, fiche(adresse));
      // Rien ne part tant qu'on n'a pas dit oui.
      expect((module.installe, module.publie, module.taille), (false, true, archive.length));
      expect(demandes, 0);
      final telechargement = module.telecharger();
      final avancees = telechargement.avancee.toList();
      expect(await telechargement.fin, isNull);
      expect((await avancees).last, 1);
      expect(demandes, 1);
      await serveur.close(force: true);

      // L'app redémarre sans réseau : le module est là.
      final apres = ModulePhotoTelecharge(tmp.path, fiche(adresse));
      expect(apres.installe, isTrue);
      expect(File(apres.commande.single).readAsStringSync(), 'programme');
      expect(Directory('${tmp.path}/module-photo').listSync(), hasLength(1));
      expect((await apres.telecharger().fin), EchecTelechargement.reseau);
      expect(apres.installe, isTrue);
    });
  });

  test('PHO-01 un téléchargement abîmé, annulé ou refusé ne laisse rien', () async {
    await avecReseau(() async {
      final serveur = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      serveur.listen((r) async {
        if (r.uri.path == '/absent') r.response.statusCode = 404;
        for (var i = 0; i < 20 && r.uri.path == '/lent'; i++) {
          r.response.add(Uint8List(1000));
          await r.response.flush();
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        r.response.add(archive);
        await r.response.close();
      });
      final base = 'http://localhost:${serveur.port}';
      Future<EchecTelechargement?> essayer(String f, {bool annuler = false}) {
        final t = ModulePhotoTelecharge(tmp.path, f).telecharger();
        if (annuler) t.annuler();
        return t.fin;
      }

      expect(await essayer(fiche('$base/m', empreinte: 'faux')), EchecTelechargement.abime);
      expect(await essayer(fiche('$base/absent')), EchecTelechargement.reseau);
      expect(await essayer(fiche('$base/lent'), annuler: true), EchecTelechargement.annule);
      expect(Directory('${tmp.path}/module-photo').listSync(), isEmpty);
      await serveur.close(force: true);
    });
  });

  test('PHO-01 la vraie fiche se lit, et sa taille est celle d’une vraie archive', () {
    final vraie = File('../../app/assets/module_photo.json').readAsStringSync();
    final module = ModulePhotoTelecharge(tmp.path, vraie);
    expect(module.taille, greaterThan(100 * 1000 * 1000));
    expect((jsonDecode(vraie) as Map)['sha256'], hasLength(64));
  });

  test('PHO-04 une photo nette passe ; petite, sombre ou floue, non', () async {
    const examinateur = ExaminateurUi();
    Future<DefautDePhoto?> defaut(String nom) async =>
        (await examinateur.examiner('$imagesDEssai/$nom'))?.defaut;
    expect(await defaut('nette.jpg'), isNull);
    expect(await defaut('photo.jpg'), isNull);
    expect(await defaut('petite.jpg'), DefautDePhoto.tropPetite);
    expect(await defaut('sombre.jpg'), DefautDePhoto.tropSombre);
    expect(await defaut('floue.jpg'), DefautDePhoto.floue);
    final faux = File('${tmp.path}/x.jpg')..writeAsStringSync('bonjour');
    expect(await examinateur.examiner(faux.path), isNull);
  });
}
