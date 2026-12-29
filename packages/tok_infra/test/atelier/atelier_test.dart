import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domaine/tok_domaine.dart';
import 'package:tok_infra/tok_infra.dart';

import 'schema.dart';

const racine = '../..';
final python = Platform.isWindows ? 'python' : 'python3';
final atelier = AtelierProcessus([python, '-m', 'atelier'], dossierDeTravail: '$racine/atelier');

/// Un faux atelier, pour provoquer chaque panne.
AtelierProcessus faux(String programme) => AtelierProcessus([python, '-c', programme]);

void main() {
  final ode = File('$racine/morceaux/ode-a-la-joie/source.musicxml').absolute.path;
  final livre = File('$racine/app/assets/morceaux/ode-a-la-joie/morceau.json').readAsStringSync();
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('tok'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('ATE-05 morceau.json respecte le schéma de l’atelier, côté Dart aussi', () {
    final schema = jsonDecode(
      File('$racine/atelier/atelier/morceau.schema.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final morceau = jsonDecode(livre) as Map<String, dynamic>;
    expect(fautes(schema, morceau), isEmpty);
    expect(fautes(schema, {...morceau, 'version': 2, 'x': 1}), hasLength(2));
  });

  test('ATE-05 l’atelier et la lecture Dart disent la même chose', () {
    final deLAtelier = lireMorceauJson(livre).morceau;
    final deDart =
        (const LecteurFichiers().lire(File(ode).readAsBytesSync(), ode) as ImportReussi).morceau;
    List<Object> notes(Morceau m) => [
      for (final n in m.notes)
        (n.id, n.hauteur, n.main, n.mesure, n.debut, n.duree, n.resonance, n.petite),
    ];
    expect(notes(deLAtelier), notes(deDart));
    expect(deLAtelier.tempo, deDart.tempo);
    expect(deLAtelier.titre, deDart.titre);
    expect(
      [for (final m in deLAtelier.mesures) (m.debut, m.duree, m.temps, m.unite)],
      [for (final m in deDart.mesures) (m.debut, m.duree, m.temps, m.unite)],
    );
  });

  test('ATE-05 un morceau.json abîmé est refusé', () {
    for (final texte in ['{}', '[]', 'x', livre.replaceFirst('"version": 1', '"version": 9')]) {
      expect(() => lireMorceauJson(texte), throwsFormatException);
    }
  });

  test('ATE-09 un morceau sans dessin se lit', () {
    final lu = lireMorceauJson(livre.replaceFirst('"dessins": true', '"dessins": false'));
    expect(lu.dessins, isFalse);
    expect(lu.morceau.passages, hasLength(4));
  });

  test('ATE-11 un import transmet l’avancement et finit sans échec', () async {
    final travail = atelier.importer(ode, vers: '${tmp.path}/ode');
    final etapes = travail.avancement.toList();
    expect(await travail.fin, isNull);
    expect(await etapes, contains((etape: 'dessin', fait: 3, total: 8)));
    expect(File('${tmp.path}/ode/morceau.json').readAsStringSync(), livre);
    expect(await atelier.redessiner('${tmp.path}/ode').fin, isNull);
  });

  test('ATE-11 chaque erreur devient un EchecImport', () async {
    final vide = File('${tmp.path}/vide.musicxml')..createSync();
    final vers = '${tmp.path}/x';
    Future<RaisonEchec?> raison(Atelier a) async =>
        (await a.importer(vide.path, vers: vers).fin)?.raison;
    expect(await raison(atelier), RaisonEchec.vide);
    expect(await raison(const AtelierProcessus(['tok-absent'])), RaisonEchec.atelierAbsent);
    expect(await raison(faux('raise Exception("panne")')), RaisonEchec.illisible);
    expect(await raison(faux('print("bavardage"); print("{}")')), isNull);
    expect(await raison(faux('print(\'{"erreur": "inconnue"}\'); exit(1)')), RaisonEchec.illisible);
  });

  test('ATE-11 annuler arrête l’atelier et ne laisse rien', () async {
    final lent = faux(
      'import os,sys,time; '
      'os.makedirs(os.path.join(os.path.dirname(sys.argv[4]), ".x.chantier")); '
      'print(\'{"etape": "dessin", "fait": 1, "total": 2}\', flush=True); time.sleep(60)',
    );
    final travail = lent.importer(ode, vers: '${tmp.path}/x');
    await travail.avancement.first;
    expect(tmp.listSync(), hasLength(1));
    travail.annuler();
    expect((await travail.fin)?.raison, RaisonEchec.annule);
    expect(tmp.listSync(), isEmpty);
  });
}
