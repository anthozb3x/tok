import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tok_application/tok_application.dart';
import 'package:tok_domain/tok_domain.dart';
import 'package:tok_infra/tok_infra.dart';

const root = '../..';
const odeId = PieceId('ode-a-la-joie');

Future<Map<String, List<int>>> ode() async {
  final folder = Directory('$root/app/assets/morceaux/ode-a-la-joie');
  return {
    for (final f in folder.listSync(recursive: true).whereType<File>())
      f.path.substring(folder.path.length + 1).replaceAll(r'\', '/'): f.readAsBytesSync(),
  };
}

Take take(int passage, int score) => Take(
  passage: passage,
  score: Score(score),
  hands: PlayedHands.both,
  speed: Speed(90),
  velocities: [Force(0.25), Force(0), Force(1)],
);

void main() {
  late Directory tmp;
  late FolderPieceRepository repository;
  late FileProgressRepository progress;
  final yesterday = DateTime(2026, 12, 28, 20);

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('tok');
    repository = FolderPieceRepository(
      tmp.path,
      AtelierProcess([
        Platform.isWindows ? 'python' : 'python3',
        '-m',
        'atelier',
      ], workingFolder: '$root/atelier'),
      examples: {odeId.value: ode},
    );
    progress = FileProgressRepository(tmp.path);
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  File copy(String name, {String Function(String)? retouch}) {
    final text = File('$root/morceaux/ode-a-la-joie/source.musicxml').readAsStringSync();
    return File('${tmp.path}/$name')..writeAsStringSync(retouch?.call(text) ?? text);
  }

  test('REP-02 the Ode is there at first launch, and does not come back on its own', () async {
    expect(await repository.list(), isEmpty);
    await repository.installExamples();
    final card = (await repository.list()).single;
    expect((card.title, card.measures, card.passages, card.hands), ('Ode à la joie', 16, 4, 2));
    final open = (await repository.open(odeId))!;
    expect((open.drawings.ribbons.length, open.drawings.pages.length), (4, 4));
    await repository.delete(odeId);
    await repository.installExamples();
    expect(await repository.list(), isEmpty);
    await repository.installExamples(still: true);
    expect(await repository.list(), hasLength(1));
  });

  test('REP-07 a failed import adds nothing', () async {
    final fake = File('${tmp.path}/faux.musicxml')..writeAsStringSync('bonjour');
    final result = await repository.add(fake.path).result;
    expect((result as AdditionFailed).failure.reason, FailureReason.unreadable);
    expect(await repository.list(), isEmpty);
    expect(Directory('${tmp.path}/morceaux').listSync(), isEmpty);
  });

  test('REP-08 replacing keeps the progress if the note ids have not changed', () async {
    final add = AddPiece(repository, progress);
    final file = copy('Für Élise.musicxml');
    final card = ((await add(file.path).result) as PieceAdded).card;
    expect(card.id.value, 'fur-elise');
    await progress.keep(card.id, Disc(4).engrave(take(1, 90), yesterday).disc);

    // The same content under another name is recognized.
    expect((await add.alreadyThere(copy('autre.musicxml').path))?.id, card.id);
    expect(await add.alreadyThere(copy('x.musicxml', retouch: (t) => '$t\n').path), isNull);

    Future<int> engraved() async => (await progress.read(card.id, passages: 4)).engraved;
    copy('Für Élise.musicxml', retouch: (t) => t.replaceFirst('minute>100', 'minute>90'));
    await (await add.replace(file.path, card.id)).result;
    expect((await repository.open(card.id))!.piece.tempo.perMinute, 90);
    expect(await engraved(), 1);
    copy('Für Élise.musicxml', retouch: (t) => t.replaceFirst('id="n1"', 'id="neuve"'));
    await (await add.replace(file.path, card.id)).result;
    expect(await engraved(), 0);
    expect(await repository.list(), hasLength(1));
    // "Garder les deux" finds a new name.
    final two = (await add(file.path).result) as PieceAdded;
    expect(two.card.id.value, 'fur-elise-2');
  });

  test('REP-09 renaming stays after a restart', () async {
    await repository.installExamples();
    await repository.rename(odeId, title: 'Hymne', composer: 'L. v. B.');
    final card = (await FolderPieceRepository(tmp.path, const AtelierProcess([''])).list()).single;
    expect((card.title, card.composer), ('Hymne', 'L. v. B.'));
    expect((await repository.open(odeId))!.piece.notes, hasLength(81));
  });

  test('REP-11 the pieces are in the data folder, a damaged folder is ignored', () async {
    expect(repository.folder, tmp.path);
    await repository.installExamples();
    expect(Directory('${tmp.path}/morceaux/ode-a-la-joie').existsSync(), isTrue);
    File('${tmp.path}/morceaux/casse/morceau.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"version": 1');
    expect(await repository.list(), hasLength(1));
    expect(await repository.open(const PieceId('casse')), isNull);
    File('${tmp.path}/morceaux/ode-a-la-joie/ruban/02.svg').deleteSync();
    expect((await repository.open(odeId))!.drawings.absent, isTrue);
  });

  test('PRO-01 a take is kept with its score, hand, velocities and date', () async {
    await progress.keep(odeId, Disc(4).engrave(take(2, 87), yesterday).disc);
    final disc = await FileProgressRepository(tmp.path).read(odeId, passages: 4);
    final Groove(take: reread, :date) = disc.grooves[2]!;
    expect((reread.score.value, reread.hands, reread.speed.percent), (87, PlayedHands.both, 90));
    expect(reread.velocities.map((i) => i.value), [0.25, 0, 1]);
    expect(date, yesterday);
  });

  test('PRO-03 an interrupted write leaves the old version', () async {
    final disc = Disc(4).engrave(take(1, 90), yesterday).disc;
    await progress.keep(odeId, disc);
    // The app is killed while preparing the new version.
    File('${tmp.path}/progression/ode-a-la-joie.json.neuf')
        .writeAsStringSync('{"version": 2, "pri');
    final after = FileProgressRepository(tmp.path);
    expect((await after.read(odeId, passages: 4)).engraved, 1);
    expect(after.damaged, isEmpty);
    // And writes launched together follow each other without mixing.
    await Future.wait([for (var i = 0; i < 20; i++) after.keep(odeId, i.isEven ? disc : Disc(4))]);
    expect((await after.read(odeId, passages: 4)).engraved, 0);
  });

  test('PRO-04 an unreadable file is set aside, not erased', () async {
    final file = File('${tmp.path}/progression/ode-a-la-joie.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"version": 2, "prises": {"1": {"score": 900}}}');
    expect((await progress.read(odeId, passages: 4)).engraved, 0);
    expect(progress.damaged, ['${file.path}.abime']);
    expect(File('${file.path}.abime').readAsStringSync(), contains('900'));
    await progress.keep(odeId, Disc(4).engrave(take(1, 90), yesterday).disc);
    expect((await progress.read(odeId, passages: 4)).engraved, 1);
  });

  test('PRO-05 the format has a version, and the old one is converted', () async {
    final file = File('${tmp.path}/progression/ode-a-la-joie.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '{"version": 1, "passages": [{"numero": 3, "score": 88, '
        '"intensites": [0.5], "date": "2026-12-01T10:00:00"}]}',
      );
    final disc = await progress.read(odeId, passages: 4);
    expect(disc.take(3)!.score.value, 88);
    expect(disc.take(3)!.hands, PlayedHands.right);
    await progress.keep(odeId, disc);
    expect((jsonDecode(file.readAsStringSync()) as Map)['version'], 3);
    expect(progress.damaged, isEmpty);
  });

  test('GUI-07 GUI-09 PRO-05 every hand is kept, and version 2 opens without loss', () async {
    File('${tmp.path}/progression/ode-a-la-joie.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '{"version": 2, "prises": {"1": {"score": 88, "mains": "gauche", "vitesse": 70, '
        '"intensites": [0.5], "date": "2026-12-01T10:00:00"}}}',
      );
    final old = await progress.read(odeId, passages: 4);
    expect(old.takeWith(1, PlayedHands.left)!.score.value, 88);
    final both = old.engrave(take(1, 81), yesterday).disc;
    await progress.keep(odeId, both);
    final after = await FileProgressRepository(tmp.path).read(odeId, passages: 4);
    expect(after.takeWith(1, PlayedHands.left)!.score.value, 88);
    expect(after.takeWith(1, PlayedHands.both)!.score.value, 81);
    expect(after.take(1)!.hands, PlayedHands.left);
    expect(progress.damaged, isEmpty);
  });

  test('PRO-06 PRO-08 the play time and the last piece are kept', () async {
    await progress.addTime(yesterday, const Duration(minutes: 3));
    await progress.addTime(yesterday, const Duration(seconds: 30));
    await progress.holdLast(odeId);
    final after = FileProgressRepository(tmp.path);
    expect((await after.playTime()).days, {DateTime(2026, 12, 28): const Duration(seconds: 210)});
    expect(await after.lastPiece(), odeId);
    await after.forget(odeId);
    expect(await after.lastPiece(), isNull);
    expect((await after.playTime()).days, hasLength(1));
  });

  test(
    'CTL-08 CTL-09 a correction goes through the atelier, reads back and can be undone',
    () async {
      final file = copy(
        'fausse.musicxml',
        retouch: (t) => t.replaceFirst(
          '<note id="n27"><pitch><step>E</step><octave>4</octave></pitch><duration>2',
          '<note id="n27"><pitch><step>E</step><octave>4</octave></pitch><duration>1',
        ),
      );
      final card = ((await repository.add(file.path).result) as PieceAdded).card;
      await progress.keep(
        card.id,
        Disc(4).engrave(take(1, 90), yesterday).disc.engrave(take(2, 90), yesterday).disc,
      );
      final open = (await repository.open(card.id))!;
      final doubt = open.checkup.toVerify.single;
      expect((doubt.kind, doubt.measure, doubt.found!.value), (DoubtKind.rhythm, 6, 3.5));
      expect(open.corrected, isFalse);

      final draft = Draft.of(
        open.piece,
        measure: 6,
        hand: Hand.right,
      ).choose(2).changeDuration(Beat.one).changePitch(Pitch(61)).add().delete();
      final correct = CorrectMeasure(repository, progress);
      expect(await correct(open, draft), isNull);
      final after = (await repository.open(card.id))!;
      // What the editor showed is what the atelier wrote.
      expect(
        [
          for (final n in Draft.of(after.piece, measure: 6, hand: Hand.right).notes)
            (n.id, n.pitch, n.start.value, n.duration.value),
        ],
        [for (final n in draft.notes) (n.id, n.pitch, n.start.value, n.duration.value)],
      );
      expect(after.checkup.toVerify, isEmpty);
      expect(after.corrected, isTrue);
      expect((await progress.read(card.id, passages: 4)).grooves.keys, [1]);

      expect(await correct.cancel(after), isNull);
      final returned = (await repository.open(card.id))!;
      expect(returned.checkup.toVerify, hasLength(1));
      expect(returned.piece.notes.firstWhere((n) => n.id.value == 'n27').duration.value, 0.5);
    },
  );

  test('CTL-04 the status of a doubt is kept, and a damaged review blocks nothing', () async {
    await repository.installExamples();
    final checkup = const Checkup().report(6, Hand.left);
    await repository.keepCheckup(odeId, checkup.confirm(checkup.doubts.single));
    final doubt = (await repository.open(odeId))!.checkup.doubts.single;
    expect((doubt.kind, doubt.hand), (DoubtKind.reported, Hand.left));
    expect(doubt.status, DoubtStatus.confirmed);
    File('${tmp.path}/morceaux/ode-a-la-joie/controle.json').writeAsStringSync('{');
    expect((await repository.open(odeId))!.checkup.doubts, isEmpty);
  });
}
