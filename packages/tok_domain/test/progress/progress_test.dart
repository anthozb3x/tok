import 'package:test/test.dart';
import 'package:tok_domain/tok_domain.dart';

import '../play/runs.dart';

Take take(int passage, int score, {int notes = 15, PlayedHands hands = PlayedHands.right}) => Take(
  passage: passage,
  score: Score(score),
  hands: hands,
  speed: Speed.initial,
  velocities: [for (var i = 0; i < notes; i++) Force(i / 15)],
);

void main() {
  final date = DateTime(2026, 12, 29, 21);

  test('PRO-02 an equal or better take replaces, a worse one does not', () {
    final initial = Disc(4).engrave(take(1, 90), date).disc;
    final equal = initial.engrave(take(1, 90), date.add(const Duration(days: 1)));
    expect(equal.best, isNull);
    expect(equal.disc.grooves[1]!.date.day, 30);
    final less = initial.engrave(take(1, 85), date);
    expect(less.best!.score.value, 90);
    expect(identical(less.disc, initial), isTrue);
    expect(() => initial.engrave(take(1, 79), date), throwsArgumentError);
  });

  test('GUI-07 the best take of each hand is kept, and the passage shows the best of all', () {
    final right = Disc(4).engrave(take(1, 90), date).disc;
    final left = right.engrave(take(1, 85, hands: PlayedHands.left), date);
    expect(left.best!.score.value, 90);
    final disc = left.disc;
    expect(disc.takeWith(1, PlayedHands.left)!.score.value, 85);
    expect(disc.takeWith(1, PlayedHands.right)!.score.value, 90);
    expect((disc.take(1)!.hands, disc.engraved), (PlayedHands.right, 1));
    expect(disc.handsOf(1), [PlayedHands.right, PlayedHands.left]);
    // A tie shows the latest, and replaces only its own hand.
    final again = disc.engrave(take(1, 90, hands: PlayedHands.left), date).disc;
    expect((again.take(1)!.hands, again.takes.length), (PlayedHands.left, 2));
    final both = again.engrave(take(1, 80, hands: PlayedHands.both), date).disc;
    expect(both.handsOf(1), [PlayedHands.both]);
    expect(both.withPassages(4, erased: {1}).takes, isEmpty);
  });

  test('GUI-01 GUI-02 the way goes hand by hand, then passage by passage', () {
    final ode = readOde();
    PassageStep step(int passage, PlayedHands hands) => (passage: passage, hands: hands);
    final fresh = Guide(ode, Disc(4));
    expect(fresh.steps, hasLength(12));
    expect(fresh.steps.take(4), [
      step(1, PlayedHands.right),
      step(1, PlayedHands.left),
      step(1, PlayedHands.both),
      step(2, PlayedHands.right),
    ]);
    expect(fresh.first, step(1, PlayedHands.right));

    // A passage for one hand has one step, an empty one has none.
    final small = smallPiece([note('a', 60, 0), note('b', 40, 33, hand: Hand.left)], measures: 12);
    expect(Guide(small, Disc(3)).steps, [step(1, PlayedHands.right), step(3, PlayedHands.left)]);
  });

  test(
    'GUI-07 GUI-10 GUI-11 the next step comes from the disc, and what was skipped comes back',
    () {
      final ode = readOde();
      var disc = Disc(4)
          .engrave(take(1, 90), date)
          .disc
          .engrave(take(2, 90, hands: PlayedHands.both), date)
          .disc;
      PassageStep step(int passage, PlayedHands hands) => (passage: passage, hands: hands);
      expect(Guide(ode, disc).first, step(1, PlayedHands.left));
      // Both hands validate the whole passage 2.
      expect(Guide(ode, disc).after(step(1, PlayedHands.both)), step(3, PlayedHands.right));
      for (final p in [3, 4]) {
        disc = disc.engrave(take(p, 90, hands: PlayedHands.both), date).disc;
      }
      expect(Guide(ode, disc).after(step(4, PlayedHands.both)), step(1, PlayedHands.left));
      disc = disc.engrave(take(1, 90, hands: PlayedHands.left), date).disc;
      // The only step left is not offered after itself.
      expect(Guide(ode, disc).after(step(1, PlayedHands.both)), isNull);
      disc = disc.engrave(take(1, 90, hands: PlayedHands.both), date).disc;
      expect(Guide(ode, disc).first, isNull);
    },
  );

  test('PRO-08 the next passage is the first one not engraved', () {
    var disc = Disc(3);
    expect(disc.next, 1);
    disc = disc.engrave(take(1, 90), date).disc.engrave(take(3, 95), date).disc;
    expect(disc.next, 2);
    expect((disc.engraved, disc.complete, disc.bestScore!.value), (2, false, 95));
    disc = disc.engrave(take(2, 80), date).disc;
    expect((disc.next, disc.complete), (1, true));
    // A piece that became shorter loses the extra passages.
    expect(disc.withPassages(2).engraved, 2);
    expect(disc.withPassages(3, erased: {1}).next, 1);
  });

  test('PRO-01 the velocities of a take find their notes again', () {
    final ode = readOde();
    final disc = Disc(4).engrave(take(1, 90), date).disc;
    final forces = disc.forces(ode, 1);
    // The first note has no force: it was missed.
    expect(forces, hasLength(14));
    expect(forces[NoteId('n2')]!.value, closeTo(1 / 15, 1e-9));
    expect(disc.forces(ode, 2), isEmpty);
    final change = Disc(4).engrave(take(1, 90, notes: 3), date).disc;
    expect(change.forces(ode, 1), isEmpty);
  });

  test('PRO-06 time does not count inactivity', () {
    final clock = FakeClock();
    final counter = PlayCounter(clock)..sign();
    for (var i = 0; i < 10; i++) {
      clock.advance(2000);
      counter.sign();
    }
    // An hour away from the keyboard counts thirty seconds at most.
    clock.advance(3600 * 1000);
    counter.sign();
    expect(counter.stop(), const Duration(seconds: 50));
    clock.advance(3600 * 1000);
    expect(counter.stop(), Duration.zero);
  });

  test('PRO-07 the week shows the last seven days', () {
    final beats = const PlayTime()
        .add(date, const Duration(minutes: 5))
        .add(date, const Duration(minutes: 5))
        .add(DateTime(2026, 12, 23), const Duration(minutes: 1))
        .add(DateTime(2026, 12, 22), const Duration(minutes: 9));
    final week = beats.week(date);
    expect(week.first.$1, DateTime(2026, 12, 23));
    expect(week.map((j) => j.$2.inMinutes), [1, 0, 0, 0, 0, 0, 10]);
  });
}
