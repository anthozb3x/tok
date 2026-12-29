import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/features/navigation/navigation_view_model.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import 'screens_test.dart' show disc;
import 'repertoire_test.dart' show odeCopy;
import 'support/bench.dart';
import 'support/fake_services.dart';

void main() {
  testWidgets('PRO-01 an engraved take is kept right away', (tester) async {
    final bench = Bench(tester);
    await bench.openOde();
    await bench.label('Prise');
    await bench.playTake();
    final kept = bench.progress.discs[odeId]!.grooves[1]!;
    expect((kept.take.score.value, kept.take.hands), (100, PlayedHands.right));
    expect(kept.take.velocities, hasLength(15));
    expect(kept.date, bench.calendar.today);
  });

  testWidgets('PRO-02 the best take stays, and the app says so', (tester) async {
    final bench = Bench(tester)..progress.discs[odeId] = disc({1: 96, 2: 90});
    await bench.openOde(passage: 1);
    await bench.label('Prise');
    await bench.playTake(keep: (rank) => rank > 1);
    expect(find.text('87 % cette fois. Ta meilleure prise reste : 96 %.'), findsOneWidget);
    expect(bench.progress.discs[odeId]!.take(1)!.score.value, 96);
  });

  testWidgets('PRO-04 a damaged file is announced', (tester) async {
    final bench = Bench(tester)..progress.damaged = ['/x.abime'];
    await bench.mount();
    await bench.settle();
    await bench.button('Un fichier était illisible');
    await bench.settle();
    expect(find.textContaining('Je l’ai gardé de côté'), findsOneWidget);
  });

  testWidgets('PRO-06 listening and playing count, the book and the pause do not', (tester) async {
    final bench = Bench(tester);
    int seconds() => bench.progress.played.days.values.fold(0, (s, d) => s + d.inSeconds);
    await bench.openOde();
    await bench.wait(const Duration(seconds: 40), image: 1000);
    expect(seconds(), 0);
    await bench.label('Écouter');
    await bench.wait(const Duration(seconds: 10), image: 100);
    await bench.pianoKey(LogicalKeyboardKey.escape);
    expect(seconds(), inInclusiveRange(9, 11));
    await bench.label('Apprendre');
    await bench.play(64);
    await bench.wait(const Duration(seconds: 2), image: 100);
    await bench.play(64);
    await bench.button('Pause');
    await bench.wait(const Duration(minutes: 5), image: 10000);
    await bench.label('Au livre');
    expect(seconds(), inInclusiveRange(11, 14));
  });

  testWidgets('PRO-07 the Progress screen shows the passages, the week and the pieces', (
    tester,
  ) async {
    final bench = Bench(
      tester,
      pieces: [readOde(), odeCopy('lune', 'Clair de lune'), odeCopy('bach', 'Prélude')],
    );
    bench.progress
      ..discs[odeId] = disc({1: 96})
      ..discs[const PieceId('bach')] = disc({1: 90, 2: 91, 3: 92, 4: 93})
      ..last = odeId;
    for (final (day, minutes) in [(23, 20), (25, 35), (26, 15), (28, 50), (29, 10)]) {
      bench.progress.played = bench.progress.played.add(
        DateTime(2026, 12, day),
        Duration(minutes: minutes),
      );
    }
    await bench.mount();
    await bench.button('Progrès');
    await bench.settle();
    expect(find.text('5 passages gravés'), findsOneWidget);
    expect(find.text('2 h 10 au piano'), findsOneWidget);
    // December 29, 2026 is a Tuesday.
    final days = tester.widget<PianoWeek>(find.byType(PianoWeek)).days;
    expect(days.last, (name: 'mar.', minutes: 10, time: '10 min'));
    expect(days.first, (name: 'mer.', minutes: 20, time: '20 min'));
    expect(find.text('1 passage sur 4, meilleure prise 96 %'), findsOneWidget);
    expect(find.text('4 passages sur 4, en entier'), findsOneWidget);
    expect(find.text('Pas commencé'), findsOneWidget);
    await bench.compare('22-progres');
  });

  testWidgets('PRO-08 "Reprendre" opens the last piece at its first passage not engraved', (
    tester,
  ) async {
    final bench = Bench(tester)
      ..progress.discs[odeId] = disc({1: 96, 3: 90})
      ..progress.last = odeId;
    await bench.mount();
    await bench.go(const ProgressLocation());
    await bench.label('Reprendre « Ode à la joie »');
    await bench.settle();
    expect((bench.loaded.desk.open.id, bench.loaded.number), (odeId, 2));
  });

  testWidgets('PRO-09 without data, the screen invites to play', (tester) async {
    final bench = Bench(tester);
    await bench.mount();
    await bench.go(const ProgressLocation());
    expect(find.textContaining('Grave un premier passage'), findsOneWidget);
    await bench.compare('22-progres-vide');
    await bench.label('Jouer un premier passage');
    await bench.settle();
    expect(bench.loaded.number, 1);
  });
}
