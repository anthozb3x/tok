import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_design/src/controls/actionable.dart';
import 'package:tok_design/src/keyboard/drawn_key.dart';
import 'package:tok_design/tok_design.dart';

import 'gallery/preparation.dart';

PianoPose pose(WidgetTester tester) => tester.widget<DrawnPose>(find.byType(DrawnPose)).pose;

DrawnKey pianoKey(WidgetTester tester, int midi) => tester.widget<DrawnKey>(
  find.descendant(of: find.byKey(ValueKey(midi)), matching: find.byType(DrawnKey)),
);

void main() {
  testWidgets('DES-03 le piano change de pied à chaque temps', (tester) async {
    await tester.pumpWidget(frame(const WalkingPiano(pose: PianoPose.walking, tempo: 120)));
    expect(pose(tester), PianoPose.walking);
    await tester.pump(const Duration(milliseconds: 501));
    expect(pose(tester), PianoPose.step);
    await tester.pump(const Duration(milliseconds: 500));
    expect(pose(tester), PianoPose.walking);
    for (final p in PianoPose.values) {
      await tester.pumpWidget(frame(WalkingPiano(pose: p)));
      expect(pose(tester), p);
    }
  });

  testWidgets('DES-04 avec moins d’animations, le piano reste assis', (tester) async {
    for (final p in PianoPose.values) {
      await tester.pumpWidget(frame(WalkingPiano(pose: p), still: true));
      await tester.pump(const Duration(seconds: 2));
      expect(pose(tester), PianoPose.waiting);
    }
  });

  testWidgets('DES-05 le clavier montre chaque état, un nom, et se joue à la souris', (
    tester,
  ) async {
    adjust(tester, const Size(1440, 300));
    final events = <String>[];
    await tester.pumpWidget(
      frame(
        DrawnKeyboard(
          states: const {64: PianoKeyState.toPlay, 66: PianoKeyState.wrong},
          pressed: const {48},
          names: const {60: 'do'},
          onPress: (m) => events.add('+$m'),
          onRelease: (m) => events.add('-$m'),
        ),
      ),
    );
    expect(find.byType(DrawnKey), findsNWidgets(61));
    expect(pianoKey(tester, 64).state, PianoKeyState.toPlay);
    expect(pianoKey(tester, 66).state, PianoKeyState.wrong);
    expect(pianoKey(tester, 48).pressed, isTrue);
    expect(pianoKey(tester, 50).state, PianoKeyState.normal);
    expect(find.text('do'), findsOneWidget);
    await tester.tapAt(tester.getCenter(find.byKey(const ValueKey(61))));
    expect(events, ['+61', '-61']);

    await tester.pumpWidget(frame(const DrawnKeyboard(off: true)));
    expect(pianoKey(tester, 60).state, PianoKeyState.off);
  });

  testWidgets('DES-06 le clavier zoome avec une transition', (tester) async {
    adjust(tester, const Size(1440, 300));
    double width() => tester.getSize(find.byKey(const ValueKey(60))).width;
    await tester.pumpWidget(frame(const DrawnKeyboard()));
    expect(width(), 40);
    await tester.pumpWidget(frame(DrawnKeyboard(span: KeySpan.around([60, 64]))));
    await tester.pump(const Duration(milliseconds: 450));
    expect(width(), inExclusiveRange(40, 96));
    await tester.pumpAndSettle();
    expect(width(), 96);
  });

  testWidgets('DES-07 une étiquette est centrée sur sa touche, et la touche la déclenche', (
    tester,
  ) async {
    adjust(tester, const Size(1440, 900));
    final presses = StreamController<int>.broadcast();
    addTearDown(presses.close);
    final actions = <String>[];
    KeyLabel label(int pianoKey, String text, {bool main = false}) =>
        KeyLabel(pianoKey: pianoKey, text: text, main: main, action: () => actions.add(text));
    await tester.pumpWidget(
      frame(
        Ambience(
          presses: presses.stream,
          child: TokScreen(
            title: 'Essai',
            labels: [label(60, 'Apprendre', main: true), label(74, 'Main droite')],
          ),
        ),
      ),
    );
    final button = find.widgetWithText(TokButton, 'Apprendre');
    expect(tester.getCenter(button).dx, closeTo(14.5 * 40, 1));
    expect(tester.widget<TokButton>(button).style, TokButtonStyle.full);
    expect(tester.getBottomLeft(button).dy, lessThan(900 - 196));
    await tester.tap(button);
    presses.add(74);
    presses.add(75);
    await tester.pump();
    expect(actions, ['Apprendre', 'Main droite']);
  });

  testWidgets('DES-08 le disque a un emplacement par passage et une trace par prise', (
    tester,
  ) async {
    await tester.pumpWidget(
      frame(
        const DrawnDisc(
          grooves: [
            [0.2, 0.9],
            null,
            null,
          ],
        ),
      ),
    );
    final drawing = find.descendant(of: find.byType(DrawnDisc), matching: find.byType(CustomPaint));
    // Le disque, 4 cercles pour 3 emplacements, une étiquette, et un seul tracé.
    final circles = paints;
    for (var i = 0; i < 5; i++) {
      circles.circle();
    }
    expect(
      drawing,
      circles
        ..path()
        ..circle(),
    );
    expect(find.bySemanticsLabel('Disque, 1 passage gravé sur 3'), findsOneWidget);
  });

  testWidgets('DES-09 les commandes se pilotent au clavier et montrent le focus', (tester) async {
    adjust(tester, const Size(1000, 900));
    var clicks = 0;
    bool active = false;
    int choice = 0;
    double value = 0.5;
    var text = 'Do';
    await tester.pumpWidget(
      frame(
        StatefulBuilder(
          builder: (_, setState) => Column(
            children: [
              TokButton('Bouton', action: () => clicks++),
              Toggle(name: 'Son', active: active, onChange: (v) => setState(() => active = v)),
              SegmentedChoice(
                name: 'Main',
                choice: const ['Droite', 'Gauche'],
                active: choice,
                onChoice: (i) => setState(() => choice = i),
              ),
              TokCursor(name: 'Volume', value: value, onChange: (v) => setState(() => value = v)),
              TokTextField(caption: 'Titre', value: text, onChange: (t) => text = t),
              const TokCard(content: TokText('Carte')),
            ],
          ),
        ),
      ),
    );
    Future<void> tap(LogicalKeyboardKey t) async {
      await tester.sendKeyEvent(t);
      await tester.pump();
    }

    void contourVisible() => expect(
      tester.widgetList<FocusContour>(find.byType(FocusContour)).where((c) => c.visible),
      hasLength(1),
    );

    await tap(LogicalKeyboardKey.tab);
    contourVisible();
    await tap(LogicalKeyboardKey.enter);
    expect(clicks, 1);
    await tap(LogicalKeyboardKey.tab);
    contourVisible();
    await tap(LogicalKeyboardKey.space);
    expect(active, isTrue);
    await tap(LogicalKeyboardKey.tab);
    await tap(LogicalKeyboardKey.arrowRight);
    expect(choice, 1);
    await tap(LogicalKeyboardKey.tab);
    await tap(LogicalKeyboardKey.tab);
    contourVisible();
    await tap(LogicalKeyboardKey.arrowRight);
    expect(value, closeTo(0.55, 0.001));
    await tap(LogicalKeyboardKey.tab);
    contourVisible();
    await tester.enterText(find.byType(EditableText), 'Valse');
    expect(text, 'Valse');
    expect(find.byType(TokCard), findsOneWidget);
  });

  testWidgets('DES-13 un écran vide tient en quelques lignes et pose tout le cadre', (
    tester,
  ) async {
    adjust(tester, const Size(1440, 900));
    await tester.pumpWidget(frame(const TokScreen(title: 'Vide', piano: WalkingPiano())));
    expect(find.byType(TokHeader), findsOneWidget);
    expect(find.byType(WalkingPiano), findsOneWidget);
    final keyboard = tester.getRect(find.byType(DrawnKeyboard));
    expect(keyboard, const Rect.fromLTRB(0, 704, 1440, 900));
    expect(find.bySemanticsLabel('Vide'), findsOneWidget);
  });

  testWidgets('DES-13 la page du livre tourne, puis se pose', (tester) async {
    adjust(tester, const Size(1000, 400));
    Widget book(int n) =>
        frame(OpenBook(number: n, left: TokText('gauche $n'), right: TokText('droite $n')));
    await tester.pumpWidget(book(1));
    await tester.pumpWidget(book(2));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('gauche 1'), findsOneWidget);
    expect(find.text('droite 2'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('gauche 1'), findsNothing);
    expect(find.text('gauche 2'), findsOneWidget);
  });
}
