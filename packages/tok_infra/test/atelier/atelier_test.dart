import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domain/tok_domain.dart';
import 'package:tok_infra/tok_infra.dart';

import 'schema.dart';

const root = '../..';
final python = Platform.isWindows ? 'python' : 'python3';
final atelier = AtelierProcess([python, '-m', 'atelier'], workingFolder: '$root/atelier');

/// Un faux atelier, pour provoquer chaque panne.
AtelierProcess fake(String program) => AtelierProcess([python, '-c', program]);

void main() {
  final ode = File('$root/morceaux/ode-a-la-joie/source.musicxml').absolute.path;
  final book = File('$root/app/assets/morceaux/ode-a-la-joie/morceau.json').readAsStringSync();
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('tok'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('ATE-05 morceau.json respecte le schéma de l’atelier, côté Dart aussi', () {
    final schema = jsonDecode(
      File('$root/atelier/atelier/morceau.schema.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final piece = jsonDecode(book) as Map<String, dynamic>;
    expect(mistakes(schema, piece), isEmpty);
    expect(mistakes(schema, {...piece, 'version': 2, 'x': 1}), hasLength(2));
  });

  test('ATE-05 l’atelier et la lecture Dart disent la même chose', () {
    final fromAtelier = readPieceJson(book).piece;
    final fromDart =
        (const FileReader().read(File(ode).readAsBytesSync(), ode) as ImportSucceeded).piece;
    List<Object> notes(Piece m) => [
      for (final n in m.notes)
        (n.id, n.pitch, n.hand, n.measure, n.start, n.duration, n.resonance, n.grace),
    ];
    expect(notes(fromAtelier), notes(fromDart));
    expect(fromAtelier.tempo, fromDart.tempo);
    expect(fromAtelier.title, fromDart.title);
    expect(
      [for (final m in fromAtelier.measures) (m.start, m.duration, m.beats, m.unit)],
      [for (final m in fromDart.measures) (m.start, m.duration, m.beats, m.unit)],
    );
  });

  test('ATE-05 un morceau.json abîmé est refusé', () {
    for (final text in ['{}', '[]', 'x', book.replaceFirst('"version": 1', '"version": 9')]) {
      expect(() => readPieceJson(text), throwsFormatException);
    }
  });

  test('ATE-09 un morceau sans dessin se lit', () {
    final read = readPieceJson(book.replaceFirst('"dessins": true', '"dessins": false'));
    expect(read.drawings, isFalse);
    expect(read.piece.passages, hasLength(4));
  });

  test('ATE-11 un import transmet l’avancement et finit sans échec', () async {
    final job = atelier.import(ode, to: '${tmp.path}/ode');
    final stages = job.stageProgress.toList();
    expect(await job.end, isNull);
    expect(await stages, contains((stage: 'dessin', done: 3, total: 8)));
    expect(File('${tmp.path}/ode/morceau.json').readAsStringSync(), book);
    expect(await atelier.redraw('${tmp.path}/ode').end, isNull);
  });

  test('ATE-11 chaque erreur devient un EchecImport', () async {
    final empty = File('${tmp.path}/vide.musicxml')..createSync();
    final to = '${tmp.path}/x';
    Future<FailureReason?> reason(Atelier a) async =>
        (await a.import(empty.path, to: to).end)?.reason;
    expect(await reason(atelier), FailureReason.empty);
    expect(await reason(const AtelierProcess(['tok-absent'])), FailureReason.atelierMissing);
    expect(await reason(fake('raise Exception("panne")')), FailureReason.unreadable);
    expect(await reason(fake('print("bavardage"); print("{}")')), isNull);
    expect(
      await reason(fake('print(\'{"erreur": "inconnue"}\'); exit(1)')),
      FailureReason.unreadable,
    );
  });

  test('ATE-11 annuler arrête l’atelier et ne laisse rien', () async {
    final slow = fake(
      'import os,sys,time; '
      'os.makedirs(os.path.join(os.path.dirname(sys.argv[4]), ".x.chantier")); '
      'print(\'{"etape": "dessin", "fait": 1, "total": 2}\', flush=True); time.sleep(60)',
    );
    final job = slow.import(ode, to: '${tmp.path}/x');
    await job.stageProgress.first;
    expect(tmp.listSync(), hasLength(1));
    job.cancel();
    expect((await job.end)?.reason, FailureReason.cancelled);
    expect(tmp.listSync(), isEmpty);
  });
}
