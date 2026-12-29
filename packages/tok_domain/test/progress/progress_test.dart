import 'package:test/test.dart';
import 'package:tok_domain/tok_domain.dart';

import '../play/runs.dart';

Take take(int passage, int score, {int notes = 15}) => Take(
  passage: passage,
  score: Score(score),
  hands: PlayedHands.right,
  speed: Speed.initial,
  velocities: [for (var i = 0; i < notes; i++) Force(i / 15)],
);

void main() {
  final date = DateTime(2026, 12, 29, 21);

  test('PRO-02 une prise égale ou meilleure remplace, une moins bonne non', () {
    final initial = Disc(4).engrave(take(1, 90), date).disc;
    final equal = initial.engrave(take(1, 90), date.add(const Duration(days: 1)));
    expect(equal.best, isNull);
    expect(equal.disc.grooves[1]!.date.day, 30);
    final less = initial.engrave(take(1, 85), date);
    expect(less.best!.score.value, 90);
    expect(identical(less.disc, initial), isTrue);
    expect(() => initial.engrave(take(1, 79), date), throwsArgumentError);
  });

  test('PRO-08 le prochain passage est le premier non gravé', () {
    var disc = Disc(3);
    expect(disc.next, 1);
    disc = disc.engrave(take(1, 90), date).disc.engrave(take(3, 95), date).disc;
    expect(disc.next, 2);
    expect((disc.engraved, disc.complete, disc.bestScore!.value), (2, false, 95));
    disc = disc.engrave(take(2, 80), date).disc;
    expect((disc.next, disc.complete), (1, true));
    // Un morceau devenu plus court perd les passages en trop.
    expect(disc.withPassages(2).engraved, 2);
    expect(disc.withPassages(3, erased: {1}).next, 1);
  });

  test('PRO-01 les intensités d’une prise retrouvent leurs notes', () {
    final ode = readOde();
    final disc = Disc(4).engrave(take(1, 90), date).disc;
    final forces = disc.forces(ode, 1);
    // La première note a une force nulle : elle était ratée.
    expect(forces, hasLength(14));
    expect(forces[NoteId('n2')]!.value, closeTo(1 / 15, 1e-9));
    expect(disc.forces(ode, 2), isEmpty);
    final change = Disc(4).engrave(take(1, 90, notes: 3), date).disc;
    expect(change.forces(ode, 1), isEmpty);
  });

  test('PRO-06 le temps ne compte pas l’inactivité', () {
    final clock = FakeClock();
    final counter = PlayCounter(clock)..sign();
    for (var i = 0; i < 10; i++) {
      clock.advance(2000);
      counter.sign();
    }
    // Une heure de pause devant l'écran compte trente secondes au plus.
    clock.advance(3600 * 1000);
    counter.sign();
    expect(counter.stop(), const Duration(seconds: 50));
    clock.advance(3600 * 1000);
    expect(counter.stop(), Duration.zero);
  });

  test('PRO-07 la semaine montre les sept derniers jours', () {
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
