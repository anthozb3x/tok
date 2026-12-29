import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_design/src/sheet/drawing.dart';
import 'package:tok_design/src/sheet/drawn_sheet.dart';
import 'package:tok_design/tok_design.dart';

import 'gallery/preparation.dart';

const ode = '../../app/assets/morceaux/ode-a-la-joie';
Drawing read(String path) => readVerovioDrawing(File('$ode/$path').readAsStringSync());

/// Two tied whole notes, in Verovio's form.
const tied = '''
<svg width="200px" height="50px" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
  <defs><path id="T" transform="scale(1,-1)" d="M0 0H10V10H0Z"/></defs>
  <svg viewBox="0 0 2000 500"><g transform="translate(100, 0)"><g class="measure"><g class="staff">
    <path d="M0 100L1800 100" stroke-width="10"/><path d="M0 300L1800 300" stroke-width="10"/>
    <g class="layer"><g id="a" class="note"><g class="notehead"><use xlink:href="#T" transform="translate(200, 200)"/></g></g>
    <g id="b" class="note"><g class="notehead"><use xlink:href="#T" transform="translate(900, 200)"/></g></g></g></g>
    <g class="tie" data-startid="#a"><path d="M210 200L890 200" stroke-width="9"/></g>
  </g></g></svg>
</svg>''';

SheetPainter painter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(of: find.byType(DrawnSheet), matching: find.byType(CustomPaint)),
            )
            .painter!
        as SheetPainter;

bool alreadyPlayedOnly(Symbol gesture, List<dynamic> arguments) =>
    gesture == #drawPath &&
    (arguments[1] as Paint).color.toARGB32() == Tones.alreadyPlayed.toARGB32();

void main() {
  test('PEI-01 the SVG becomes placed traces, with the id of their note', () {
    final drawing = readVerovioDrawing(tied);
    expect(drawing.size, const Size(200, 50));
    // 100 + 200 units, at scale 1/10, and a symbol flipped upwards.
    expect(drawing.notes['a'], const Rect.fromLTRB(30, 19, 31, 20));
    expect(drawing.traces.where((t) => t.role == Role.staff).map((t) => t.thickness), [1, 1]);
    expect(drawing.measures.single, const Rect.fromLTRB(10, 10, 190, 30));
    expect(drawing.strip(['a'])!.top, 10 - Drawing.margin);
    expect(drawing.strip(['absente']), isNull);
    final passage = read('ruban/02.svg');
    expect(passage.notes, hasLength(20));
    expect(passage.measures, hasLength(4));
    expect(passage.traces.any((t) => t.note == 'n20' && t.role == Role.head), isTrue);
  });

  test('PEI-02 every element of the examples is known', () {
    for (final kind in ['ruban', 'passages']) {
      for (var i = 1; i <= 4; i++) {
        expect(read('$kind/0$i.svg').unknown, isEmpty);
      }
    }
  });

  test('PEI-02 an unknown element is reported and the rest is drawn', () {
    final reported = <FlutterErrorDetails>[];
    final before = FlutterError.onError;
    FlutterError.onError = reported.add;
    addTearDown(() => FlutterError.onError = before);
    final drawing = readVerovioDrawing(
      '<svg width="9" height="9"><image/><g transform="skewX(3)"/><rect width="5" height="5"/>'
      '<polygon points="0,0 5,0 5,5"/><polyline points="0 0 5 5" stroke-width="1"/></svg>',
    );
    expect(drawing.unknown, {'image', 'skewX()'});
    expect(drawing.traces, hasLength(3));
    expect('${reported.single.exception}', contains('image'));
  });

  testWidgets('PEI-03 the ribbon and the page of the Ode to Joy match the picture', (tester) async {
    adjust(tester, const Size(1000, 1240));
    await tester.pumpWidget(
      frame(
        ColoredBox(
          color: Tones.lightPaper,
          child: Column(
            children: [
              for (final (path, height, states, steps, measure) in [
                ('ruban/01.svg', 280.0, <String, NoteState>{}, <String>[], null),
                (
                  'ruban/02.svg',
                  280.0,
                  {
                    for (var i = 20; i < 25; i++) 'n$i': NoteState.played,
                    'n30': NoteState.doubtful,
                  },
                  ['n26'],
                  null,
                ),
                (
                  'passages/02.svg',
                  680.0,
                  {for (var i = 25; i < 29; i++) 'n$i': NoteState.missed},
                  <String>[],
                  1,
                ),
              ])
                SizedBox(
                  height: height,
                  child: DrawnSheet(
                    drawing: read(path),
                    description: path,
                    states: states,
                    steps: steps,
                    highlightedMeasure: measure,
                    ribbon: path.startsWith('ruban'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await compare('partition_ode');
  });

  testWidgets('PEI-04 changing the state of a note repaints without reading the drawing again', (
    tester,
  ) async {
    adjust(tester, const Size(900, 300));
    final drawing = readVerovioDrawing(tied);
    Widget sheet(Map<String, NoteState> states) =>
        frame(DrawnSheet(drawing: drawing, description: '', states: states));
    await tester.pumpWidget(sheet(const {}));
    final before = painter(tester);
    await tester.pumpWidget(sheet(const {'a': NoteState.played}));
    final after = painter(tester);
    expect(after.shouldRepaint(before), isTrue);
    expect(identical(after.drawing, before.drawing), isTrue);
    final zone = find.descendant(of: find.byType(DrawnSheet), matching: find.byType(CustomPaint));
    expect(zone, paints..something(alreadyPlayedOnly));
    await tester.pumpWidget(sheet(const {'b': NoteState.toPlay}));
    expect(zone, isNot(paints..something(alreadyPlayedOnly)));
    await tester.pumpWidget(sheet(const {'b': NoteState.missed}));
    expect(zone, paints..clipPath());
    await tester.pumpWidget(sheet(const {'b': NoteState.doubtful}));
    expect(zone, paints..rrect(style: PaintingStyle.stroke));
  });

  testWidgets('PEI-05 the highlight slides from one step to the next', (tester) async {
    adjust(tester, const Size(900, 300));
    final drawing = read('ruban/02.svg');
    Widget sheet(String id) => frame(DrawnSheet(drawing: drawing, description: '', steps: [id]));
    await tester.pumpWidget(sheet('n20'));
    final initial = painter(tester).strip!;
    expect(initial, drawing.strip(['n20']));
    await tester.pumpWidget(sheet('n21'));
    await tester.pump(const Duration(milliseconds: 60));
    final arrival = drawing.strip(['n21'])!;
    expect(painter(tester).strip!.left, inExclusiveRange(initial.left, arrival.left));
    await tester.pump(const Duration(milliseconds: 300));
    expect(painter(tester).strip, arrival);
  });

  testWidgets('PEI-05 a long ribbon follows the current step', (tester) async {
    adjust(tester, const Size(300, 300));
    final drawing = read('ruban/02.svg');
    final pair = <double>[];
    for (final id in ['n20', 'n37']) {
      await tester.pumpWidget(
        frame(DrawnSheet(drawing: drawing, description: '', steps: [id], ribbon: true)),
      );
      await tester.pump(const Duration(milliseconds: 400));
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final p = painter(tester);
      p.paint(canvas, const Size(300, 300));
      pair.add(p.strip!.center.dx);
    }
    expect(pair.last - pair.first, greaterThan(300));
  });

  testWidgets('PEI-06 a tied note is colored entirely, tie included', (tester) async {
    adjust(tester, const Size(900, 300));
    await tester.pumpWidget(
      frame(
        DrawnSheet(
          drawing: readVerovioDrawing(tied),
          description: '',
          states: const {'a': NoteState.played},
          ties: const {'b': 'a'},
        ),
      ),
    );
    expect(
      find.descendant(of: find.byType(DrawnSheet), matching: find.byType(CustomPaint)),
      paints
        ..something(alreadyPlayedOnly)
        ..something(alreadyPlayedOnly)
        ..something(alreadyPlayedOnly),
    );
  });

  testWidgets('PEI-07 painting a ribbon of 17 notes takes less than 8 ms', (tester) async {
    final drawing = read('ruban/03.svg');
    final ids = drawing.notes.keys.toList();
    expect(ids.length, greaterThanOrEqualTo(17));
    const turns = 60;
    await tester.runAsync(() async {
      Future<void> paint(int i) async {
        final recorder = ui.PictureRecorder();
        SheetPainter(
          drawing: drawing,
          states: {for (final id in ids.take(i % ids.length)) id: NoteState.played},
          strip: drawing.strip([ids[i % ids.length]]),
          ribbon: true,
        ).paint(Canvas(recorder), const Size(892, 280));
        final image = await recorder.endRecording().toImage(892, 280);
        image.dispose();
      }

      for (var i = 0; i < 10; i++) {
        await paint(i);
      }
      final stopwatch = Stopwatch()..start();
      for (var i = 0; i < turns; i++) {
        await paint(i);
      }
      final average = stopwatch.elapsedMicroseconds / turns / 1000;
      debugPrint('ruban peint en ${average.toStringAsFixed(2)} ms');
      expect(average, lessThan(8));
    });
  });

  test('TRA-04 ribbons go end to end, staves aligned, and adding one moves nothing', () {
    final ribbons = [for (var i = 1; i <= 3; i++) read('ruban/0$i.svg')];
    final two = Drawing.row(ribbons.take(2).toList());
    final three = Drawing.row(ribbons);
    expect(two.measures, hasLength(8));
    expect(two.size.width, ribbons[0].size.width + ribbons[1].size.width);
    expect(two.measures.map((m) => m.top.toStringAsFixed(3)).toSet(), hasLength(1));
    expect(two.notes['n20']!.left, ribbons[0].size.width + ribbons[1].notes['n20']!.left);
    for (final id in two.notes.keys) {
      expect(three.notes[id]!.left, two.notes[id]!.left);
    }
  });

  testWidgets('TRA-15 painting 50 ribbons end to end takes less than 8 ms', (tester) async {
    final ribbons = [for (var i = 1; i <= 4; i++) read('ruban/0$i.svg')];
    final row = Drawing.row([for (var i = 0; i < 50; i++) ribbons[i % 4]]);
    expect(row.measures, hasLength(200));
    await tester.runAsync(() async {
      Future<void> paint(int i) async {
        final recorder = ui.PictureRecorder();
        SheetPainter(
          drawing: row,
          states: {for (final id in row.notes.keys) id: NoteState.played},
          strip: row.measures[(i * 7) % 200],
          ribbon: true,
        ).paint(Canvas(recorder), const Size(892, 156));
        final image = await recorder.endRecording().toImage(892, 156);
        image.dispose();
      }

      for (var i = 0; i < 10; i++) {
        await paint(i);
      }
      final stopwatch = Stopwatch()..start();
      for (var i = 0; i < 60; i++) {
        await paint(i);
      }
      expect(stopwatch.elapsedMicroseconds / 60 / 1000, lessThan(8));
    });
  });

  testWidgets('PEI-08 the sheet has a description', (tester) async {
    await tester.pumpWidget(
      frame(DrawnSheet(drawing: readVerovioDrawing(tied), description: 'Passage 2, mesures 5 à 8')),
    );
    expect(find.bySemanticsLabel('Passage 2, mesures 5 à 8'), findsOneWidget);
  });
}
