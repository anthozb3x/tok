import 'package:test/test.dart';
import 'package:tok_domain/tok_domain.dart';

import 'runs.dart';

void main() {
  final ode = readOde();

  Run run(
    Mode mode, {
    int passage = 1,
    PlayedHands hands = PlayedHands.right,
    Speed speed = Speed.initial,
    int? measure,
    bool countIn = true,
    bool? wait,
    bool straight = false,
    Piece? piece,
  }) {
    final m = piece ?? ode;
    return Run(
      m,
      SessionRequest(
        passage: m.passages[passage - 1],
        mode: mode,
        hands: hands,
        speed: speed,
        measure: measure,
        countIn: countIn,
        straight: straight,
        // Unless asked otherwise, the takes of these tests are at tempo.
        wait: wait ?? mode != Mode.take,
      ),
    );
  }

  List<int> pitches(Iterable<Note> notes) => [for (final n in notes) n.pitch.midi];

  test('JEU-01 a session is about a passage, a hand, a mode and a tempo', () {
    final p = run(Mode.learn, passage: 2, hands: PlayedHands.left, speed: Speed(100));
    expect(p.session.position, 16);
    expect(pitches(p.session.expected!.notes), [48]);
    expect(p.session.speed.percent, 100);
    // One can also work on a single measure.
    final m = run(Mode.learn, passage: 2, measure: 6);
    expect(m.session.position, 20);
    [67, 65, 64, 62].forEach(m.play);
    m.wait(5000);
    expect(m.result!.notes, hasLength(4));
  });

  test('JEU-02 less than 0.02 quarter note apart: a single step', () {
    final steps = NoteStep.group([
      note('a', 60, 0),
      note('b', 64, 0.019),
      note('c', 67, 0.02),
      note('d', 72, 1),
    ]);
    expect(steps.map((p) => p.notes.length), [2, 1, 1]);
  });

  test('JEU-03 while listening, the whole passage is played at tempo, with its resonance', () {
    final p = run(Mode.listen, speed: Speed(100));
    expect(pitches(p.told<TokPlayed>().map((e) => e.note)), [48, 64]);
    // 100 quarter notes per minute: one every 600 ms.
    p.wait(590);
    expect(p.told<TokPlayed>(), hasLength(2));
    p.wait(20);
    expect(p.told<TokPlayed>(), hasLength(3));
    p.wait(9600);
    expect(p.told<TokPlayed>(), hasLength(19));
    expect(p.told<TokReleased>(), hasLength(19));
    expect(p.result, isNull);

    final pedal = run(
      Mode.listen,
      speed: Speed(100),
      piece: smallPiece([note('a', 60, 0, resonance: 3)]),
    );
    pedal.wait(2900);
    expect(pedal.told<TokReleased>(), isEmpty);
    pedal.wait(150);
    expect(pedal.told<TokReleased>(), hasLength(1));
  });

  test('TRA-02 TRA-06 straight through, listening goes from the open passage to the end', () {
    final all = run(Mode.listen, speed: Speed(100), straight: true);
    all.wait(39000);
    // 64 quarter notes at 100 per minute: 38.4 seconds.
    expect(all.told<TokPlayed>().map((e) => e.note.id), ode.notes.map((n) => n.id));
    expect(all.told<TokReleased>(), hasLength(81));
    expect(all.told<SessionFinished>(), hasLength(1));

    final end = run(Mode.listen, passage: 3, straight: true);
    expect(end.session.position, 32);
    end.wait(28000);
    expect(end.told<TokPlayed>().map((e) => e.note.measure).toSet(), {
      for (var m = 9; m <= 16; m++) m,
    });
  });

  test('TRA-03 a note held across two passages keeps sounding', () {
    final piece = smallPiece([
      note('a', 60, 15, duration: 2),
      note('b', 64, 16),
      note('c', 48, 14, resonance: 5),
    ], measures: 5);
    final p = run(Mode.listen, speed: Speed(100), piece: piece, straight: true);
    p.wait(16500);
    expect(pitches(p.told<TokPlayed>().map((e) => e.note)), [48, 60, 64]);
    expect(p.told<TokReleased>(), isEmpty);
    p.wait(600);
    expect(pitches(p.told<TokReleased>().map((e) => e.note)), [60, 64]);
    p.wait(3000);
    expect(p.told<TokReleased>(), hasLength(3));
  });

  test('TRA-04 a position tells its passage', () {
    expect([-4.0, 0.0, 15.9, 16.0, 63.0, 64.0].map((p) => ode.passageAt(p).number), [
      1,
      1,
      1,
      2,
      4,
      4,
    ]);
  });

  test('JEU-04 learning waits, and a step is played in any order', () {
    final chord = smallPiece([note('a', 60, 0), note('b', 64, 0), note('c', 67, 1)]);
    final p = run(Mode.learn, piece: chord);
    p.wait(60000);
    expect(p.session.position, 0);
    p.play(64);
    expect(p.told<StepDone>(), isEmpty);
    p.play(60);
    expect(p.told<StepDone>(), hasLength(1));
    p.wait(60000);
    expect(p.session.position, 1);
    p.play(67);
    p.wait(5000);
    expect(p.result!.score.value, 100);
  });

  test('JEU-05 an unexpected note is a mistake, gives the names and does not step back', () {
    final p = run(Mode.learn);
    p.play(64);
    p.wait(1000);
    p.play(70);
    final fake = p.told<NoteWrong>().single;
    expect(fake.pitch.name(NoteNames.french), 'la♯');
    expect(fake.expected.map((h) => h.name(NoteNames.french)), ['mi']);
    p.play(64);
    expect(p.told<StepDone>(), hasLength(2));
  });

  test('JEU-06 playing the previous step again is allowed for 120 ms', () {
    for (final (ms, mistakes) in [(119, 0), (120, 1)]) {
      final p = run(Mode.learn);
      [64, 64].forEach(p.play);
      p.clock.advance(ms);
      // The expected step is an F: the E has just been played.
      p.play(64);
      expect(p.told<NoteWrong>(), hasLength(mistakes));
    }
  });

  test('JEU-07 Tok plays the other hand up to the next step, then waits', () {
    final m = smallPiece([
      note('a', 72, 0),
      note('b', 74, 2),
      note('g1', 48, 0, hand: Hand.left),
      note('g2', 50, 1, hand: Hand.left),
      note('g3', 52, 2, hand: Hand.left),
    ]);
    final p = run(Mode.learn, piece: m, speed: Speed(100));
    List<int> played() => pitches(p.told<TokPlayed>().map((e) => e.note));
    p.wait(3000);
    expect(played(), isEmpty);
    p.play(72);
    expect(played(), [48]);
    p.wait(1010);
    expect(played(), [48, 50]);
    p.wait(9000);
    expect(played(), [48, 50]);
    p.play(74);
    expect(played(), [48, 50, 52]);
    p.wait(5000);
    expect(p.told<TokReleased>(), hasLength(3));
    expect(p.session.state, SessionState.finished);
  });

  test('JEU-08 a take starts with a count-in of one measure', () {
    final p = run(Mode.take, speed: Speed(100));
    expect(p.session.position, -4);
    p.wait(2399);
    expect(p.told<MetronomeBeat>().map((b) => b.countIn), [1, 2, 3, 4]);
    expect(p.told<TokPlayed>(), isEmpty);
    p.wait(2);
    expect(p.told<MetronomeBeat>().last.countIn, isNull);
    expect(p.told<TokPlayed>(), hasLength(1));
    expect(run(Mode.take, countIn: false).session.position, 0);
  });

  test('JEU-09 a note is correct within 240 ms, whatever the tempo', () {
    for (final speed in [Speed(40), Speed(120)]) {
      for (final (offset, correct) in [(-239, 1), (239, 1), (-240, 0), (240, 0)]) {
        final p = run(
          Mode.take,
          speed: speed,
          countIn: false,
          piece: smallPiece([note('z', 72, 0), note('a', 60, 2)]),
        );
        p.clock.now += speed.of(Tempo(60)).duration(Beat(2)) + Duration(milliseconds: offset);
        p.play(60);
        expect(p.told<NoteCorrect>(), hasLength(correct), reason: '$offset ms à $speed');
      }
    }
  });

  test('JEU-09 the closest note is chosen and only counts once', () {
    final p = run(
      Mode.take,
      countIn: false,
      speed: Speed(100),
      piece: smallPiece([note('a', 60, 0.0), note('b', 60, 0.3), note('c', 60, 2)]),
    );
    p.clock.advance(200);
    p.play(60);
    expect(p.told<NoteCorrect>().single.note.id.value, 'b');
    p.play(60);
    expect(p.told<NoteCorrect>().last.note.id.value, 'a');
    p.play(60);
    expect(p.told<NoteWrong>(), hasLength(1));
  });

  test('JEU-10 a forgotten note is missed, an extra note is a mistake', () {
    final p = run(Mode.take);
    final perfect = p.perfectRun();
    p.replay([...perfect.take(3), (perfect[3].$1, 80), ...perfect.skip(4)]);
    expect(p.told<NoteMissed>().single.note.id.value, 'n4');
    expect(p.told<NoteWrong>().single.expected.single.midi, 67);
    expect((p.result!.correct, p.result!.mistakes), (14, 1));
    // (14 - 0.5) / 15
    expect(p.result!.score.value, 90);
  });

  test('JEU-11 a grace note in its place is never a mistake', () {
    final m = smallPiece([
      note('a', 60, 0),
      note('p', 62, 0.875, duration: 0.125, grace: true),
      note('b', 64, 1),
    ]);
    final learn = run(Mode.learn, piece: m);
    [60, 62, 64].forEach(learn.play);
    learn.wait(6000);
    expect(learn.result!.mistakes, 0);
    expect(learn.result!.notes, hasLength(2));

    final take = run(Mode.take, piece: m, countIn: false, speed: Speed(100));
    take.replay([(0, 60), (900, 62), (1000, 64)]);
    expect((take.result!.mistakes, take.result!.score.value), (0, 100));
  });

  test('JEU-12 the score of learning', () {
    expect(Score.learn(notes: 15, mistakes: 0).value, 100);
    expect(Score.learn(notes: 15, mistakes: 3).value, 83);
    final p = run(Mode.learn);
    for (final n in ode.notesOf(ode.passages.first).where((n) => n.hand == Hand.right)) {
      if (n.id.value == 'n1') [90, 91, 92].forEach(p.play);
      p.play(n.pitch.midi);
      p.wait(200);
    }
    p.wait(5000);
    expect(p.result!.score.value, 83);
    expect(p.told<PassageEngraved>(), isEmpty);
  });

  test('JEU-13 the score of a take', () {
    expect(Score.take(correct: 15, mistakes: 0, notes: 15).value, 100);
    expect(Score.take(correct: 12, mistakes: 3, notes: 15).value, 70);
    expect(Score.take(correct: 1, mistakes: 9, notes: 15).value, 0);
  });

  test('JEU-14 engraving takes 80%: 12 notes out of 15, not 11', () {
    expect(Score(80).engraves, isTrue);
    expect(Score(79).engraves, isFalse);
    expect(Score.correctToEngrave(mistakes: 0, notes: 15), 12);
    for (final (correct, engraves) in [(12, true), (11, false)]) {
      final p = run(Mode.take, passage: 2);
      p.replay(p.perfectRun().take(correct).toList(), end: 9000);
      expect(p.result!.correct, correct);
      expect(p.told<PassageEngraved>(), hasLength(engraves ? 1 : 0));
    }
    // A single measure does not engrave the whole passage.
    final p = run(Mode.take, measure: 1);
    p.replay(p.perfectRun().take(4).toList(), end: 9000);
    expect(p.result!.score.value, 100);
    expect(p.told<PassageEngraved>(), isEmpty);
  });

  test('JEU-14 the stuck measure is the one missing the most notes', () {
    final p = run(Mode.take, passage: 2);
    final keys = p.perfectRun()..removeRange(4, 7);
    p.replay(keys.take(11).toList(), end: 9000);
    expect(p.result!.stuckMeasure, 6);
  });

  test('JEU-15 an engraved take keeps the velocity of every note', () {
    final p = run(Mode.take);
    final keys = p.perfectRun();
    var before = 0;
    for (final (i, (ms, midi)) in keys.indexed) {
      p.wait(ms - before);
      before = ms;
      if (i != 2) p.play(midi, Force(i / 15));
    }
    p.wait(5000);
    final take = p.told<PassageEngraved>().single.take;
    expect(take.velocities, hasLength(15));
    expect(take.velocities[14].value, closeTo(14 / 15, 1e-9));
    expect(take.velocities[2].value, 0);
    expect((take.passage, take.score.value, take.hands), (1, 93, PlayedHands.right));
  });

  test('JEU-16 the tempo goes from 40 to 120 in steps of 10, and does not move during a take', () {
    expect(Speed.initial.percent, 70);
    for (final fake in [30, 45, 130]) {
      expect(() => Speed(fake), throwsArgumentError);
    }
    expect(Speed(110).next.percent, 120);
    expect(Speed(120).next.percent, 40);
    final take = run(Mode.take);
    expect(take.session.changeSpeed(Speed(100)), isFalse);
    expect(take.session.speed, Speed.initial);
    take.session.pause();
    expect(take.session.changeSpeed(Speed(100)), isTrue);

    final listening = run(Mode.listen, speed: Speed(50));
    listening.wait(1200);
    expect(listening.session.position, closeTo(1, 0.001));
    expect(listening.session.changeSpeed(Speed(100)), isTrue);
    listening.wait(600);
    expect(listening.session.position, closeTo(2, 0.001));
  });

  test('JEU-17 pausing and resuming keep the position', () {
    final listening = run(Mode.listen, speed: Speed(100));
    listening.wait(900);
    listening.log.addAll(listening.session.pause());
    // Nothing keeps sounding during the pause.
    expect(listening.told<TokReleased>(), hasLength(listening.told<TokPlayed>().length));
    listening.wait(60000);
    expect(listening.session.position, closeTo(1.5, 0.001));
    listening.log.addAll(listening.session.resume());
    listening.wait(310);
    expect(listening.session.position, closeTo(2, 0.03));

    final learn = run(Mode.learn);
    learn.play(64);
    learn.wait(5000);
    learn.session.pause();
    learn.play(64);
    expect(learn.told<StepDone>(), hasLength(1));
    learn.session.resume();
    learn.play(64);
    expect(learn.told<StepDone>(), hasLength(2));
  });

  test('JEU-17 a resumed take starts over, after a new count-in', () {
    final p = run(Mode.take);
    p.play(64);
    p.wait(5000);
    p.session.pause();
    p.wait(1000);
    p.log.clear();
    p.log.addAll(p.session.resume());
    expect(p.session.position, -4);
    p.replay([for (final (ms, m) in p.perfectRun()) (ms + 6000, m)]);
    expect(p.told<MetronomeBeat>().take(4).map((b) => b.countIn), [1, 2, 3, 4]);
    expect(p.result!.score.value, 100);
  });

  test('JEU-18 if the hand does not play here, the session says why', () {
    final m = smallPiece([note('a', 60, 0)]);
    for (final mode in [Mode.learn, Mode.take]) {
      expect(
        () => run(mode, piece: m, hands: PlayedHands.left),
        throwsA(
          isA<SessionImpossible>().having((e) => e.message, 'message', contains('left hand')),
        ),
      );
    }
    expect(run(Mode.listen, piece: m, hands: PlayedHands.left).log, isNotEmpty);
  });

  test('JEU-19 the same run always gives the same result', () {
    List<String> replay(List<PianoKey> Function(Run) keys) {
      final p = run(Mode.take, passage: 3);
      p.replay(keys(p));
      return [
        for (final e in p.log) '${e.runtimeType}',
        '${p.result!.score.value} ${p.result!.mistakes}',
      ];
    }

    List<PianoKey> mistakes(Run p) => [
      for (final (i, (ms, m)) in p.perfectRun().indexed) (ms, i % 5 == 4 ? m + 1 : m),
    ];
    List<PianoKey> latency(Run p) => p.perfectRun(latency: 200);
    List<PianoKey> tooLate(Run p) => p.perfectRun(latency: 260);
    for (final (run, end) in [
      ((Run p) => p.perfectRun(), '100 0'),
      (mistakes, '74 3'),
      (latency, '100 0'),
    ]) {
      expect(replay(run).last, end);
      expect(replay(run), replay(run));
    }
    expect(int.parse(replay(tooLate).last.split(' ').first), lessThan(80));
  });

  test('JEU-20 a take waits for the right note and engraves with 12 notes found out of 15', () {
    for (final (mistakes, engraves) in [(3, true), (4, false)]) {
      final p = run(Mode.take, passage: 2, wait: true);
      expect(p.told<MetronomeBeat>(), isEmpty);
      final notes = ode.notesOf(ode.passages[1]).where((n) => n.hand == Hand.right).toList();
      for (final (i, n) in notes.indexed) {
        // We take our time, and get some notes wrong twice in a row.
        p.wait(4000);
        if (i >= 4 && i < 4 + mistakes) [90, 91].forEach(p.play);
        p.play(n.pitch.midi);
      }
      p.wait(6000);
      expect(p.told<NoteMissed>(), isEmpty);
      expect((p.result!.correct, p.result!.correctToEngrave), (15 - mistakes, 12));
      expect(p.result!.stuckMeasure, 6);
      final engraved = p.told<PassageEngraved>();
      expect(engraved, hasLength(engraves ? 1 : 0));
      if (engraves) {
        expect(engraved.single.take.velocities.where((f) => f.value == 0), hasLength(3));
      }
    }
  });

  test('JEU-20 a take that waits resumes where it was', () {
    final p = run(Mode.take, wait: true);
    [64, 64].forEach(p.play);
    p.session.pause();
    p.wait(5000);
    p.session.resume();
    expect(p.session.expected!.notes.single.id.value, 'n3');
  });

  test('JEU-16 without waiting, learning moves at tempo but engraves nothing', () {
    final p = run(Mode.learn, wait: false);
    p.replay(p.perfectRun());
    expect(p.result!.score.value, 100);
    expect(p.told<PassageEngraved>(), isEmpty);
  });
}
