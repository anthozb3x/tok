import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/features/navigation/navigation_view_model.dart';
import 'package:tok_app/features/piece/piece_state.dart';
import 'package:tok_domain/tok_domain.dart';

import 'review_test.dart' show missing;
import 'support/bench.dart';
import 'support/fake_services.dart';

const second = Duration(seconds: 1);

/// A disc with these passages engraved, with the given hands.
Disc engraved(Map<int, PlayedHands> passages) => Disc(4, [
  for (final MapEntry(key: p, value: hands) in passages.entries)
    Groove(
      Take(
        passage: p,
        score: Score(90),
        hands: hands,
        speed: Speed.initial,
        velocities: [for (var i = 0; i < 15; i++) Force.average],
      ),
      DateTime(2026, 12, 28),
    ),
]);

(int, PlayedHands, Mode?) here(Bench b) => (b.loaded.number, b.loaded.hands, b.loaded.phase.mode);

void main() {
  testWidgets('GUI-01 GUI-04 the guide starts at the first step, and Tok plays it first', (
    tester,
  ) async {
    final bench = Bench(tester);
    await bench.openOde(passage: 3);
    await bench.label('Guide-moi');
    expect(here(bench), (1, PlayedHands.right, Mode.listen));
    // The take follows without a click.
    await bench.wait(const Duration(seconds: 14), image: 100);
    expect(here(bench), (1, PlayedHands.right, Mode.take));
    // Listening can be skipped, and is not asked for twice.
    await bench.button('Au livre');
    expect(bench.loaded.guided, isFalse);
    await bench.label('Guide-moi');
    expect(here(bench), (1, PlayedHands.right, Mode.take));
  });

  testWidgets('GUI-03 GUI-05 a step done goes to the next hand on its own', (tester) async {
    final bench = Bench(tester);
    await bench.openOde();
    await bench.label('Guide-moi');
    await bench.label('À toi de jouer');
    expect(here(bench), (1, PlayedHands.right, Mode.take));
    await bench.playTake(keep: (rank) => rank > 2);
    expect(find.text('La suite : passage 1, main gauche.'), findsOneWidget);
    expect(find.text('80 %'), findsOneWidget);
    await bench.compare('10-prise-gravee-guidee');
    expect(bench.loaded.phase, isA<EngravedTake>());
    await bench.wait(const Duration(seconds: 3), image: 100);
    expect(here(bench), (1, PlayedHands.left, Mode.take));
    expect(bench.progress.discs[odeId]!.handsOf(1), [PlayedHands.right]);
  });

  testWidgets('GUI-05 one can leave at once, or stay', (tester) async {
    final bench = Bench(tester)..progress.discs[odeId] = engraved({1: PlayedHands.right});
    await bench.openOde();
    await bench.label('Guide-moi');
    await bench.playTake();
    // The left hand ends on a whole note.
    await bench.wait(second, image: 100);
    await bench.label('Continuer');
    expect(here(bench), (1, PlayedHands.both, Mode.take));
    await bench.playTake();
    await bench.wait(second, image: 100);
    await bench.label('Rester ici');
    await bench.wait(const Duration(seconds: 5), image: 100);
    expect(bench.loaded.phase, isA<EngravedTake>());
    await bench.label('Passage suivant');
    expect(bench.loaded.number, 2);
  });

  testWidgets('GUI-05 nothing starts while the user is on another screen', (tester) async {
    final bench = Bench(tester)..progress.discs[odeId] = engraved({1: PlayedHands.right});
    await bench.openOde();
    await bench.label('Guide-moi');
    await bench.playTake();
    await bench.wait(second, image: 100);
    await bench.go(const ProgressLocation());
    await bench.wait(const Duration(seconds: 10), image: 100);
    expect(bench.loaded.phase, isA<EngravedTake>());
    await bench.go(const PieceLocation());
    await bench.wait(second, image: 100);
    expect(bench.loaded.phase, isA<EngravedTake>());
    await bench.wait(const Duration(seconds: 3), image: 100);
    expect(here(bench), (1, PlayedHands.both, Mode.take));
  });

  testWidgets('GUI-06 a failed step waits, and one can move on anyway', (tester) async {
    final bench = Bench(tester);
    await bench.openOde();
    await bench.label('Guide-moi');
    await bench.label('À toi de jouer');
    await bench.playTake(keep: (rank) => rank > 7);
    expect(find.text('Presque.'), findsOneWidget);
    await bench.wait(const Duration(seconds: 10), image: 100);
    expect(find.text('Presque.'), findsOneWidget);
    await bench.label('Tout reprendre');
    expect(here(bench), (1, PlayedHands.right, Mode.take));
    await bench.playTake(keep: (rank) => rank > 7);
    await bench.label('Passer quand même');
    expect(here(bench), (1, PlayedHands.left, Mode.take));
  });

  testWidgets('GUI-08 the book tells which hands are done', (tester) async {
    final bench = Bench(tester)
      ..progress.discs[odeId] = engraved({1: PlayedHands.right, 2: PlayedHands.both});
    await bench.openOde(passage: 1);
    expect(find.text('Fait : main droite'), findsOneWidget);
    await bench.label('Page d’après');
    await tester.pumpAndSettle();
    expect(find.text('Fait : les deux mains'), findsOneWidget);
  });

  testWidgets('GUI-10 a doubtful passage does not count, and the guide goes on', (tester) async {
    final bench = Bench(
      tester,
      pieces: [
        readOde().withCheckup(Checkup([missing])),
      ],
    )..progress.discs[odeId] = engraved({1: PlayedHands.both});
    await bench.openOde();
    await bench.label('Guide-moi');
    expect(bench.loaded.number, 2);
    await bench.label('À toi de jouer');
    await bench.playTake();
    expect(find.textContaining('je ne la grave pas'), findsOneWidget);
    await bench.label('Passer quand même');
    expect(here(bench), (2, PlayedHands.left, Mode.take));
  });

  testWidgets('GUI-11 GUI-13 the last passage, from the keyboard alone, up to the end', (
    tester,
  ) async {
    final bench = Bench(tester, settings: const Settings(welcomeSeen: true))
      ..progress.discs[odeId] = engraved({for (var p = 1; p <= 3; p++) p: PlayedHands.both});
    await bench.openOde(passage: 1);
    await bench.play(81);
    expect(here(bench), (4, PlayedHands.right, Mode.listen));
    await bench.play(71);
    for (final hands in PlayedHands.values) {
      expect(here(bench), (4, hands, Mode.take));
      await bench.playUnhurried();
    }
    expect(find.text('Tout est\ngravé.'), findsOneWidget);
    expect(bench.loaded.guided, isFalse);
    expect(bench.progress.discs[odeId]!.takes, hasLength(6));
  });
}
