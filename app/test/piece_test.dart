import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/features/piece/piece_state.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import 'support/bench.dart';
import 'support/fake_services.dart';

const second = Duration(seconds: 1);

WalkingPiano piano(WidgetTester t) => t.widget(find.byType(WalkingPiano));
DrawnKeyboard keyboard(WidgetTester t) => t.widget(find.byType(DrawnKeyboard));
DrawnSheet sheet(WidgetTester t) => t.widget(find.byType(DrawnSheet));
Iterable<FallingNote> notes(WidgetTester t) => t.widgetList(find.byType(FallingNote));

void main() {
  testWidgets('ECR-01 the book shows the passage, its take and its sheet, and can be browsed', (
    tester,
  ) async {
    final bench = Bench(tester);
    await bench.openOde();
    expect(find.text('Passage 1'), findsOneWidget);
    expect(find.text('Mesures 1 à 4\nMain droite'), findsOneWidget);
    expect(find.text('À graver'), findsOneWidget);
    expect(find.byType(DrawnDisc), findsOneWidget);
    expect(sheet(tester).drawing.notes, contains('n1'));
    await bench.label('Page d’après');
    // During the animation, both pages are visible.
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Passage 1'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Passage 1'), findsNothing);
    expect(find.text('Passage 2'), findsOneWidget);
    expect(sheet(tester).drawing.notes, contains('n20'));
  });

  testWidgets('ECR-02 playing the key and clicking the label do the same thing', (tester) async {
    final bench = Bench(tester);
    await bench.openOde();
    await bench.play(47);
    expect(bench.loaded.number, 2);
    await bench.play(40);
    expect(bench.loaded.number, 1);
    await bench.play(40);
    expect(bench.loaded.number, 1);
    await bench.play(74);
    expect(bench.loaded.hands, PlayedHands.left);
    await bench.label('Main gauche');
    expect(bench.loaded.hands, PlayedHands.both);
    for (final (pianoKey, text, mode) in [
      (53, 'Écouter', Mode.listen),
      (60, 'Apprendre', Mode.learn),
      (67, 'Prise', Mode.take),
    ]) {
      await bench.play(pianoKey);
      expect((bench.loaded.phase as Playing).mode, mode);
      // The key that starts the game is not a wrong note.
      expect((bench.loaded.phase as Playing).wrong, isEmpty);
      bench.vm.atBook();
      await tester.pump();
      await bench.label(text);
      expect((bench.loaded.phase as Playing).mode, mode);
      bench.vm.atBook();
      await tester.pump();
    }
  });

  testWidgets('ECR-03 while listening, the keys and the sheet follow the sound', (tester) async {
    final bench = Bench(tester);
    await bench.openOde();
    await bench.label('Écouter');
    expect(bench.sound.played.map((j) => j.$1), [48, 64]);
    expect(keyboard(tester).states, {64: PianoKeyState.toPlay});
    expect(keyboard(tester).pressed, contains(48));
    expect(sheet(tester).steps, ['n1']);
    // At 70%, a quarter note lasts 857 ms.
    await bench.wait(const Duration(milliseconds: 1750));
    expect(keyboard(tester).states, {65: PianoKeyState.toPlay});
    expect(sheet(tester).steps, ['n3']);
    expect(sheet(tester).states['n1'], NoteState.played);
    await bench.wait(const Duration(seconds: 13), image: 100);
    expect((bench.loaded.phase as Playing).finished, isTrue);
    expect(bench.sound.played, hasLength(19));
    await bench.label('À toi de jouer');
    expect((bench.loaded.phase as Playing).mode, Mode.learn);
  });

  testWidgets('ECR-04 notes fall towards their key, then wait', (tester) async {
    final bench = Bench(tester);
    await bench.openOde();
    await bench.label('Apprendre');
    await bench.play(64);
    final before = notes(tester).first;
    expect((before.pianoKey, before.toPlay), (64, true));
    expect(notes(tester).skip(1).every((n) => !n.toPlay), isTrue);
    await bench.wait(const Duration(milliseconds: 400));
    expect(notes(tester).first.position, lessThan(before.position));
    await bench.wait(const Duration(seconds: 5), image: 100);
    final loaded = notes(tester).first.position;
    await bench.wait(second);
    expect(notes(tester).first.position, loaded);
    expect(sheet(tester).steps, ['n2']);
    expect(sheet(tester).states, {'n1': NoteState.played});
  });

  testWidgets('ECR-15 a note touches the keyboard exactly when it must be played', (tester) async {
    final bench = Bench(tester);
    await bench.openOde();
    await bench.label('Prise');
    double bottom() => tester.getBottomLeft(find.byType(FallingNote).first).dy;
    // The count-in lasts four beats: 3,428 ms at 70%.
    await bench.wait(const Duration(milliseconds: 2571));
    final keyboard = tester.getTopLeft(find.byType(DrawnKeyboard)).dy;
    expect(keyboard - bottom(), closeTo(81, 2));
    await bench.wait(const Duration(milliseconds: 857));
    expect(keyboard - bottom(), closeTo(0, 2));
    await bench.play(64);
    expect((bench.loaded.phase as Playing).played, hasLength(1));
  });

  testWidgets('JEU-20 by default, a take waits and is engraved at one’s own pace', (tester) async {
    final bench = Bench(tester, settings: const Settings(welcomeSeen: true));
    await bench.openOde();
    await bench.label('Prise');
    expect((bench.loaded.phase as Playing).countIn, isNull);
    await bench.playUnhurried(mistakes: {2, 5});
    expect(find.text('87 %'), findsOneWidget);
    expect(bench.progress.discs[odeId]!.engraved, 1);
  });

  testWidgets('ECR-05 the keyboard zooms on the passage and names the keys', (tester) async {
    final bench = Bench(tester);
    await bench.openOde();
    expect(keyboard(tester).span.number, 36);
    await bench.label('Apprendre');
    final span = keyboard(tester).span;
    expect(span.number, 15);
    expect(span.contains(62) && span.contains(67), isTrue);
    expect(keyboard(tester).names[60], 'do');
    bench.vm.atBook();
    await bench.adjust(const Settings(names: NoteNames.english));
    await bench.label('Apprendre');
    expect(keyboard(tester).names[60], 'C');
  });

  testWidgets(
    'ECR-06 a wrong note stripes the key, makes the piano stumble and says what to look for',
    (tester) async {
      final bench = Bench(tester);
      await bench.openOde();
      await bench.label('Apprendre');
      await bench.play(60);
      expect(keyboard(tester).states[60], PianoKeyState.wrong);
      expect(piano(tester).pose, PianoPose.failed);
      expect(find.text('Cherche mi.'), findsOneWidget);
      await bench.wait(second);
      expect(keyboard(tester).states, {64: PianoKeyState.toPlay});
      expect(find.text('Cherche mi.'), findsNothing);
      expect(piano(tester).pose, PianoPose.walking);
    },
  );

  testWidgets('ECR-07 the pause sets the tempo and the hand, and offers three ways on', (
    tester,
  ) async {
    final bench = Bench(tester);
    await bench.openOde();
    await bench.label('Apprendre');
    await bench.play(64);
    await bench.play(64);
    await bench.wait(second);
    await bench.button('Pause');
    expect(find.textContaining('Passage 1, mesure 1.'), findsOneWidget);
    await tester.tap(find.text('80 %'));
    await tester.pump();
    expect(bench.loaded.speed.percent, 80);
    await bench.label('Reprendre');
    expect((bench.loaded.phase as Playing).played, hasLength(2));
    await bench.button('Pause');
    await bench.label('Recommencer');
    expect((bench.loaded.phase as Playing).played, isEmpty);
    await bench.button('Pause');
    await tester.tap(find.text('Gauche'));
    await tester.pump();
    await bench.label('Reprendre');
    expect((bench.loaded.phase as Playing).current.single.hand, Hand.left);
    await bench.button('Pause');
    await bench.label('Au livre');
    expect(bench.loaded.phase, isA<AtBook>());
  });

  testWidgets('ECR-08 a failed take shows where it gets stuck and offers to work on it', (
    tester,
  ) async {
    final bench = Bench(tester);
    await bench.openOde(passage: 2);
    await bench.label('Prise');
    await bench.playTake(keep: (rank) => rank < 4 || rank > 7);
    expect(find.text('11 notes justes sur 15, il en faut 12. Ça coince mesure 6.'), findsOneWidget);
    expect(sheet(tester).states.values, everyElement(NoteState.missed));
    expect(sheet(tester).states, hasLength(4));
    expect(sheet(tester).highlightedMeasure, 1);
    await bench.label('Travailler la mesure 6');
    expect((bench.loaded.phase as Playing).current.single.measure, 6);
    for (final midi in [67, 65, 64, 62]) {
      await bench.play(midi);
    }
    await bench.wait(const Duration(seconds: 6), image: 100);
    expect(find.text('Ça rentre.'), findsOneWidget);
    expect(bench.progress.discs, isEmpty);
    await bench.label('Faire une prise');
    expect((bench.loaded.phase as Playing).mode, Mode.take);
  });

  testWidgets('ECR-09 an engraved take turns to ink, traces the groove and jumps', (tester) async {
    final bench = Bench(tester);
    await bench.openOde();
    await bench.label('Prise');
    await bench.playTake();
    expect(tester.widget<TokScreen>(find.byType(TokScreen)).inverse, isTrue);
    final disc = tester.widget<DrawnDisc>(find.byType(DrawnDisc).last);
    expect((disc.trace, disc.grooves.first?.length), (true, 15));
    expect(piano(tester).pose, PianoPose.jump);
    expect(find.text('100 %'), findsOneWidget);
    expect(bench.progress.discs[odeId]!.engraved, 1);
    await tester.pumpAndSettle();
    await bench.label('Passage suivant');
    expect(bench.loaded.number, 2);
  });

  testWidgets('ECR-11 an unplugged keyboard pauses, plugging it back in lets us resume', (
    tester,
  ) async {
    final bench = Bench(tester);
    await bench.openOde();
    bench.take.unplug();
    await tester.pump();
    // In the book, nothing is interrupted.
    expect(bench.loaded.phase, isA<AtBook>());
    bench.take.plugIn();
    await bench.label('Apprendre');
    await bench.play(64);
    bench.take.unplug();
    await tester.pump();
    expect(find.text('Ton clavier est parti.'), findsOneWidget);
    expect(keyboard(tester).off, isTrue);
    bench.take.plugIn();
    await tester.pump();
    expect(find.text('Pause.'), findsOneWidget);
    await bench.label('Reprendre');
    expect((bench.loaded.phase as Playing).played, hasLength(1));
    bench.take.unplug();
    await tester.pump();
    await bench.label('Jouer avec le clavier du PC');
    expect(bench.loaded.phase, isA<Playing>());
  });

  testWidgets('ECR-12 Escape pauses, the arrows turn the pages, Tab reaches everything', (
    tester,
  ) async {
    final bench = Bench(tester);
    await bench.openOde();
    await bench.pianoKey(LogicalKeyboardKey.arrowRight);
    await bench.pianoKey(LogicalKeyboardKey.arrowRight);
    expect(bench.loaded.number, 3);
    await bench.pianoKey(LogicalKeyboardKey.arrowLeft);
    expect(bench.loaded.number, 2);
    // Tab goes through every label: we confirm the first "Apprendre".
    for (var i = 0; i < 30 && bench.loaded.phase is AtBook; i++) {
      await bench.pianoKey(LogicalKeyboardKey.tab);
      final focus = FocusManager.instance.primaryFocus!.context!;
      if (find
          .descendant(of: find.byWidget(focus.widget), matching: find.text('Apprendre'))
          .evaluate()
          .isNotEmpty) {
        await bench.pianoKey(LogicalKeyboardKey.enter);
      }
    }
    expect((bench.loaded.phase as Playing).mode, Mode.learn);
    await bench.pianoKey(LogicalKeyboardKey.escape);
    expect(bench.loaded.phase, isA<Paused>());
    await bench.pianoKey(LogicalKeyboardKey.escape);
    expect(bench.loaded.phase, isA<Playing>());
  });

  testWidgets('ECR-10 ECR-14 the Ode to Joy, passage by passage, up to "Tout est gravé"', (
    tester,
  ) async {
    final bench = Bench(tester);
    await bench.openOde();
    for (var p = 1; p <= 4; p++) {
      expect(bench.loaded.number, p);
      await bench.label('Prise');
      await bench.playTake(keep: (rank) => rank != p);
      await tester.pumpAndSettle();
      if (p < 4) await bench.label('Passage suivant');
    }
    expect(find.text('Tout est\ngravé.'), findsOneWidget);
    for (var p = 1; p <= 4; p++) {
      expect(find.text('Passage $p'), findsOneWidget);
    }
    // 14 notes out of 15, except passage 3: 16 out of 17.
    expect(find.text('93 %'), findsNWidgets(3));
    expect(find.text('94 %'), findsOneWidget);
    expect(bench.progress.discs[odeId]!.complete, isTrue);
    final disc = tester.widget<DrawnDisc>(find.byType(DrawnDisc));
    expect(disc.grooves.nonNulls, hasLength(4));

    // "Réécouter mes prises" plays the whole piece in a row.
    bench.sound.played.clear();
    await bench.label('Réécouter mes prises');
    await bench.wait(const Duration(seconds: 58), image: 100);
    expect(bench.loaded.number, 4);
    expect(bench.sound.played, hasLength(81));
  });

  testWidgets('TRA-02 TRA-04 listening straight through turns the pages with the music', (
    tester,
  ) async {
    final bench = Bench(tester);
    await bench.openOde(passage: 2);
    await bench.button('Écouter d’une traite');
    // The next passage already shows.
    expect(sheet(tester).drawing.measures, hasLength(8));
    expect(sheet(tester).steps, ['n20']);
    final place = sheet(tester).drawing.notes['n20']!.left;
    // A passage lasts 13.7 seconds at 70%.
    await bench.wait(const Duration(seconds: 14), image: 100);
    expect(bench.loaded.number, 3);
    expect(find.byType(TokScreen), findsOneWidget);
    expect(sheet(tester).drawing.measures, hasLength(12));
    expect(sheet(tester).drawing.notes['n20']!.left, place);
    expect(sheet(tester).states['n20'], NoteState.played);
    await bench.compare('05-ecouter-d-une-traite');
    await bench.wait(const Duration(seconds: 28), image: 100);
    expect((bench.loaded.phase as Playing).finished, isTrue);
    expect(bench.loaded.number, 4);
    expect(bench.sound.played, hasLength(81 - 19));

    // At the end, we listen again or work from where it left.
    await bench.label('Réécouter');
    expect(bench.loaded.number, 2);
    await bench.wait(const Duration(seconds: 43), image: 100);
    await bench.label('À toi de jouer');
    expect((bench.loaded.number, (bench.loaded.phase as Playing).mode), (2, Mode.learn));
  });

  testWidgets('TRA-11 TRA-12 straight through, a pause holds and the book opens where we stopped', (
    tester,
  ) async {
    final bench = Bench(tester);
    await bench.openOde();
    await bench.button('Écouter d’une traite');
    await bench.wait(const Duration(seconds: 15), image: 100);
    final position = bench.vm.position;
    await bench.button('Progrès');
    await bench.button('Morceau');
    await bench.label('Reprendre');
    expect(bench.vm.position, closeTo(position, 0.1));
    await bench.wait(second, image: 100);
    expect(bench.loaded.number, 2);
    await bench.label('Au livre');
    await tester.pumpAndSettle();
    expect(find.text('Passage 2'), findsOneWidget);
  });

  testWidgets('TRA-14 a MIDI piece is listened to straight through, without a sheet', (
    tester,
  ) async {
    final bench = Bench(tester, pieces: [readOde(drawings: false)]);
    await bench.openOde();
    await bench.button('Écouter d’une traite');
    expect(find.textContaining('fichier MIDI'), findsOneWidget);
    await bench.wait(const Duration(seconds: 56), image: 100);
    expect(bench.sound.played, hasLength(81));
  });

  testWidgets('ECR-07 changing tabs while playing pauses', (tester) async {
    final bench = Bench(tester);
    await bench.openOde();
    await bench.label('Apprendre');
    await bench.play(64);
    await bench.wait(second);
    await bench.play(64);
    await bench.button('Progrès');
    await bench.button('Morceau');
    expect(find.text('Pause.'), findsOneWidget);
    expect(bench.progress.played.days.values.single, greaterThan(Duration.zero));
  });

  testWidgets('ECR-03 a MIDI piece is played without a sheet', (tester) async {
    final bench = Bench(tester, pieces: [readOde(drawings: false)]);
    await bench.openOde();
    expect(find.textContaining('fichier MIDI'), findsOneWidget);
    await bench.label('Apprendre');
    expect(notes(tester), isNotEmpty);
  });
}
