import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_design/src/partition/dessin.dart';
import 'package:tok_design/src/partition/partition_dessinee.dart';
import 'package:tok_design/tok_design.dart';

import 'galerie/preparation.dart';

const ode = '../../app/assets/morceaux/ode-a-la-joie';
Dessin lire(String chemin) => lireDessinVerovio(File('$ode/$chemin').readAsStringSync());

/// Deux rondes liées, dans la forme de Verovio.
const liees = '''
<svg width="200px" height="50px" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
  <defs><path id="T" transform="scale(1,-1)" d="M0 0H10V10H0Z"/></defs>
  <svg viewBox="0 0 2000 500"><g transform="translate(100, 0)"><g class="measure"><g class="staff">
    <path d="M0 100L1800 100" stroke-width="10"/><path d="M0 300L1800 300" stroke-width="10"/>
    <g class="layer"><g id="a" class="note"><g class="notehead"><use xlink:href="#T" transform="translate(200, 200)"/></g></g>
    <g id="b" class="note"><g class="notehead"><use xlink:href="#T" transform="translate(900, 200)"/></g></g></g></g>
    <g class="tie" data-startid="#a"><path d="M210 200L890 200" stroke-width="9"/></g>
  </g></g></svg>
</svg>''';

PeintreDePartition peintre(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(
                of: find.byType(PartitionDessinee),
                matching: find.byType(CustomPaint),
              ),
            )
            .painter!
        as PeintreDePartition;

bool enDejaJoue(Symbol geste, List<dynamic> arguments) =>
    geste == #drawPath && (arguments[1] as Paint).color.toARGB32() == Tons.dejaJoue.toARGB32();

void main() {
  test('PEI-01 le SVG devient des tracés placés, avec l’id de leur note', () {
    final dessin = lireDessinVerovio(liees);
    expect(dessin.taille, const Size(200, 50));
    // 100 + 200 unités, à l'échelle 1/10, et un symbole retourné vers le haut.
    expect(dessin.notes['a'], const Rect.fromLTRB(30, 19, 31, 20));
    expect(dessin.traces.where((t) => t.role == Role.portee).map((t) => t.epaisseur), [1, 1]);
    expect(dessin.mesures.single, const Rect.fromLTRB(10, 10, 190, 30));
    expect(dessin.bande(['a'])!.top, 10 - Dessin.marge);
    expect(dessin.bande(['absente']), isNull);
    final passage = lire('ruban/02.svg');
    expect(passage.notes, hasLength(20));
    expect(passage.mesures, hasLength(4));
    expect(passage.traces.any((t) => t.note == 'n20' && t.role == Role.tete), isTrue);
  });

  test('PEI-02 tous les éléments des exemples sont connus', () {
    for (final genre in ['ruban', 'passages']) {
      for (var i = 1; i <= 4; i++) {
        expect(lire('$genre/0$i.svg').inconnus, isEmpty);
      }
    }
  });

  test('PEI-02 un élément inconnu est signalé et le reste est dessiné', () {
    final signales = <FlutterErrorDetails>[];
    final avant = FlutterError.onError;
    FlutterError.onError = signales.add;
    addTearDown(() => FlutterError.onError = avant);
    final dessin = lireDessinVerovio(
      '<svg width="9" height="9"><image/><g transform="skewX(3)"/><rect width="5" height="5"/>'
      '<polygon points="0,0 5,0 5,5"/><polyline points="0 0 5 5" stroke-width="1"/></svg>',
    );
    expect(dessin.inconnus, {'image', 'skewX()'});
    expect(dessin.traces, hasLength(3));
    expect('${signales.single.exception}', contains('image'));
  });

  testWidgets('PEI-03 le ruban et la page de l’Ode à la joie correspondent à l’image', (
    tester,
  ) async {
    regler(tester, const Size(1000, 1240));
    await tester.pumpWidget(
      cadre(
        ColoredBox(
          color: Tons.papierClair,
          child: Column(
            children: [
              for (final (chemin, hauteur, etats, pas, mesure) in [
                ('ruban/01.svg', 280.0, <String, EtatNote>{}, <String>[], null),
                (
                  'ruban/02.svg',
                  280.0,
                  {for (var i = 20; i < 25; i++) 'n$i': EtatNote.jouee, 'n30': EtatNote.douteuse},
                  ['n26'],
                  null,
                ),
                (
                  'passages/02.svg',
                  680.0,
                  {for (var i = 25; i < 29; i++) 'n$i': EtatNote.ratee},
                  <String>[],
                  1,
                ),
              ])
                SizedBox(
                  height: hauteur,
                  child: PartitionDessinee(
                    dessin: lire(chemin),
                    description: chemin,
                    etats: etats,
                    pas: pas,
                    mesureSurlignee: mesure,
                    ruban: chemin.startsWith('ruban'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    await comparer('partition_ode');
  });

  testWidgets('PEI-04 changer l’état d’une note repeint sans relire le dessin', (tester) async {
    regler(tester, const Size(900, 300));
    final dessin = lireDessinVerovio(liees);
    Widget partition(Map<String, EtatNote> etats) =>
        cadre(PartitionDessinee(dessin: dessin, description: '', etats: etats));
    await tester.pumpWidget(partition(const {}));
    final avant = peintre(tester);
    await tester.pumpWidget(partition(const {'a': EtatNote.jouee}));
    final apres = peintre(tester);
    expect(apres.shouldRepaint(avant), isTrue);
    expect(identical(apres.dessin, avant.dessin), isTrue);
    final zone = find.descendant(
      of: find.byType(PartitionDessinee),
      matching: find.byType(CustomPaint),
    );
    expect(zone, paints..something(enDejaJoue));
    await tester.pumpWidget(partition(const {'b': EtatNote.aJouer}));
    expect(zone, isNot(paints..something(enDejaJoue)));
    await tester.pumpWidget(partition(const {'b': EtatNote.ratee}));
    expect(zone, paints..clipPath());
    await tester.pumpWidget(partition(const {'b': EtatNote.douteuse}));
    expect(zone, paints..rrect(style: PaintingStyle.stroke));
  });

  testWidgets('PEI-05 la surbrillance glisse d’un pas à l’autre', (tester) async {
    regler(tester, const Size(900, 300));
    final dessin = lire('ruban/02.svg');
    Widget partition(String id) =>
        cadre(PartitionDessinee(dessin: dessin, description: '', pas: [id]));
    await tester.pumpWidget(partition('n20'));
    final depart = peintre(tester).bande!;
    expect(depart, dessin.bande(['n20']));
    await tester.pumpWidget(partition('n21'));
    await tester.pump(const Duration(milliseconds: 60));
    final arrivee = dessin.bande(['n21'])!;
    expect(peintre(tester).bande!.left, inExclusiveRange(depart.left, arrivee.left));
    await tester.pump(const Duration(milliseconds: 300));
    expect(peintre(tester).bande, arrivee);
  });

  testWidgets('PEI-05 un long ruban suit le pas en cours', (tester) async {
    regler(tester, const Size(300, 300));
    final dessin = lire('ruban/02.svg');
    final paire = <double>[];
    for (final id in ['n20', 'n37']) {
      await tester.pumpWidget(
        cadre(PartitionDessinee(dessin: dessin, description: '', pas: [id], ruban: true)),
      );
      await tester.pump(const Duration(milliseconds: 400));
      final enregistreur = ui.PictureRecorder();
      final toile = Canvas(enregistreur);
      final p = peintre(tester);
      p.paint(toile, const Size(300, 300));
      paire.add(p.bande!.center.dx);
    }
    expect(paire.last - paire.first, greaterThan(300));
  });

  testWidgets('PEI-06 une note liée se colore en entier, liaison comprise', (tester) async {
    regler(tester, const Size(900, 300));
    await tester.pumpWidget(
      cadre(
        PartitionDessinee(
          dessin: lireDessinVerovio(liees),
          description: '',
          etats: const {'a': EtatNote.jouee},
          liaisons: const {'b': 'a'},
        ),
      ),
    );
    expect(
      find.descendant(of: find.byType(PartitionDessinee), matching: find.byType(CustomPaint)),
      paints
        ..something(enDejaJoue)
        ..something(enDejaJoue)
        ..something(enDejaJoue),
    );
  });

  testWidgets('PEI-07 peindre un ruban de 17 notes prend moins de 8 ms', (tester) async {
    final dessin = lire('ruban/03.svg');
    final ids = dessin.notes.keys.toList();
    expect(ids.length, greaterThanOrEqualTo(17));
    const tours = 60;
    await tester.runAsync(() async {
      Future<void> peindre(int i) async {
        final enregistreur = ui.PictureRecorder();
        PeintreDePartition(
          dessin: dessin,
          etats: {for (final id in ids.take(i % ids.length)) id: EtatNote.jouee},
          bande: dessin.bande([ids[i % ids.length]]),
          ruban: true,
        ).paint(Canvas(enregistreur), const Size(892, 280));
        final image = await enregistreur.endRecording().toImage(892, 280);
        image.dispose();
      }

      for (var i = 0; i < 10; i++) {
        await peindre(i);
      }
      final chrono = Stopwatch()..start();
      for (var i = 0; i < tours; i++) {
        await peindre(i);
      }
      final moyenne = chrono.elapsedMicroseconds / tours / 1000;
      debugPrint('ruban peint en ${moyenne.toStringAsFixed(2)} ms');
      expect(moyenne, lessThan(8));
    });
  });

  testWidgets('PEI-08 la partition a une description', (tester) async {
    await tester.pumpWidget(
      cadre(
        PartitionDessinee(
          dessin: lireDessinVerovio(liees),
          description: 'Passage 2, mesures 5 à 8',
        ),
      ),
    );
    expect(find.bySemanticsLabel('Passage 2, mesures 5 à 8'), findsOneWidget);
  });
}
