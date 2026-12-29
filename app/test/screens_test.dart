import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domain/tok_domain.dart';

import 'support/bench.dart';
import 'support/fake_services.dart';

/// A disc where the given passages are engraved.
Disc disc(Map<int, int> scores) => Disc(4, {
  for (final MapEntry(key: p, value: score) in scores.entries)
    p: Groove(
      Take(
        passage: p,
        score: Score(score),
        hands: PlayedHands.right,
        speed: Speed.initial,
        velocities: [for (var i = 0; i < 15; i++) Force(((i * 7 + p * 5) % 10) / 10)],
      ),
      DateTime(2026, 12, 28),
    ),
});

void main() {
  const second = Duration(seconds: 1);

  group('ECR-13 the screens match their picture:', () {
    testWidgets('04 the book', (tester) async {
      final bench = Bench(tester)..progress.discs[odeId] = disc({1: 96});
      await bench.openOde();
      await bench.compare('04-le-livre');
    });

    testWidgets('05 listening', (tester) async {
      final bench = Bench(tester);
      await bench.openOde(passage: 2);
      await bench.label('Écouter');
      await bench.wait(const Duration(milliseconds: 4500));
      await bench.compare('05-ecouter');
    });

    testWidgets('06 playing', (tester) async {
      final bench = Bench(tester);
      await bench.openOde(passage: 2);
      await bench.label('Apprendre');
      for (final midi in [64, 64, 65, 67, 67]) {
        await bench.play(midi);
      }
      await bench.wait(const Duration(milliseconds: 1500));
      await bench.compare('06-en-jeu');
      await bench.play(60);
      await bench.wait(const Duration(milliseconds: 200));
      await bench.compare('06-fausse-note');
      await bench.wait(second);
      await bench.button('Pause');
      await tester.pumpAndSettle();
      await bench.compare('07-pause');
      await bench.label('Reprendre');
      bench.take.unplug();
      await tester.pumpAndSettle();
      await bench.compare('08-clavier-debranche');
    });

    testWidgets('09 failed take, 10 engraved take', (tester) async {
      final bench = Bench(tester)..progress.discs[odeId] = disc({1: 96});
      await bench.openOde(passage: 2);
      await bench.label('Prise');
      await bench.playTake(keep: (rank) => rank < 4 || rank > 7);
      await tester.pump(second);
      await bench.compare('09-prise-ratee');
      await bench.label('Tout reprendre');
      await bench.playTake(keep: (rank) => rank != 3);
      await tester.pumpAndSettle();
      await bench.compare('10-prise-gravee');
    });

    testWidgets('11 everything is engraved', (tester) async {
      final bench = Bench(tester)..progress.discs[odeId] = disc({1: 96, 2: 94, 3: 91});
      await bench.openOde();
      await bench.label('Prise');
      await bench.playTake();
      await tester.pumpAndSettle();
      await bench.compare('11-morceau-fini');
    });
  });
}
