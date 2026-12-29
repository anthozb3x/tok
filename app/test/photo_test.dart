import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/features/review/review_view_model.dart';
import 'package:tok_app/features/navigation/navigation_view_model.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import 'support/bench.dart';

Future<void> drop(Bench bench, List<String> files) async {
  bench.tester.widget<DropTarget>(find.byType(DropTarget)).onDragDone!(
    DropDoneDetails(
      files: [for (final f in files) DropItemFile(f)],
      localPosition: Offset.zero,
      globalPosition: Offset.zero,
    ),
  );
  await bench.settle();
}

List<String> pages(WidgetTester tester) => [
  for (final p in tester.widget<PageRow>(find.byType(PageRow)).pages) p.image,
];

void main() {
  testWidgets('PHO-01 le module annonce sa taille et demande avant de se télécharger', (
    tester,
  ) async {
    final bench = Bench(tester)..module.installed = false;
    await bench.mount();
    await bench.go(const ImportLocation());
    await tester.tap(find.byType(FormatCard).last);
    await bench.settle();
    expect(find.text('Il me faut des lunettes.'), findsOneWidget);
    expect(bench.module.requests, 0);
    await bench.compare('15-telecharger-le-module-photo');
    await bench.label('Télécharger, 355 Mo');
    bench.module.advance(0.4);
    await tester.pump();
    expect(find.textContaining('40 % de 355 Mo'), findsOneWidget);
    bench.module.finish(DownloadFailure.network);
    await bench.settle();
    expect(find.text(DownloadFailure.network.message), findsOneWidget);
    await bench.label('Télécharger, 355 Mo');
    await bench.label('Annuler');
    await bench.settle();
    expect(find.text('Dépose ton morceau.'), findsOneWidget);
    await tester.tap(find.byType(FormatCard).last);
    await bench.settle();
    await bench.label('Télécharger, 355 Mo');
    bench.module.finish();
    await bench.settle();
    expect(find.text('Montre-moi ta feuille.'), findsOneWidget);
  });

  testWidgets('PHO-01 un module pas encore publié se dit, sans bouton', (tester) async {
    final bench = Bench(tester)
      ..module.installed = false
      ..module.published = false;
    await bench.mount();
    await drop(bench, ['/p1.jpg']);
    expect(find.textContaining('n’est pas encore publié'), findsOneWidget);
    expect(find.textContaining('Télécharger'), findsNothing);
  });

  testWidgets('PHO-03 on ajoute, on range et on remplace des pages', (tester) async {
    final bench = Bench(tester);
    await bench.mount();
    await drop(bench, ['/p1.jpg', '/notes.txt', '/p2.PNG', '/p3-sombre.jpeg']);
    expect(pages(tester), ['/p1.jpg', '/p2.PNG', '/p3-sombre.jpeg']);
    await bench.compare('16-ranger-les-pages');

    // À la souris : la page 1 glisse sur la page 2.
    final de = tester.getCenter(find.text('Page 1'));
    await tester.dragFrom(de, tester.getCenter(find.text('Page 2')) - de);
    await tester.pumpAndSettle();
    expect(pages(tester).take(2), ['/p2.PNG', '/p1.jpg']);
    // Au clavier : les flèches déplacent la page qui a le focus.
    Focus.of(tester.element(find.text('Page 1'))).requestFocus();
    await tester.pump();
    await bench.pianoKey(LogicalKeyboardKey.arrowRight);
    expect(pages(tester).take(2), ['/p1.jpg', '/p2.PNG']);

    bench.picker.response = '/p3.jpg';
    await bench.label('Refaire la page 3');
    await bench.settle();
    bench.picker.response = '/p4.jpg';
    await bench.label('Ajouter une page');
    await bench.settle();
    expect(pages(tester), ['/p1.jpg', '/p2.PNG', '/p3.jpg', '/p4.jpg']);
    await tester.tap(find.widgetWithText(TokButton, 'Retirer').last);
    await tester.pump();
    await bench.label('Lire les pages');
    await bench.settle();
    expect(bench.pieces.readPhotos, ['/p1.jpg', '/p2.PNG', '/p3.jpg']);
    bench.pieces.job!.advance(1, 3, stage: 'photo');
    await tester.pump();
    expect(find.textContaining('Page 2 sur 3.'), findsOneWidget);
    bench.pieces.job!.finish();
    await bench.settle();
  });

  testWidgets('PHO-04 une mauvaise photo est signalée avant la lecture', (tester) async {
    final bench = Bench(tester);
    await bench.mount();
    for (final (photo, flaw) in [
      ('/petite.jpg', 'trop petite'),
      ('/sombre.jpg', 'trop sombre'),
      ('/floue.jpg', 'floue'),
      ('/abimee.jpg', 'illisible'),
    ]) {
      await drop(bench, [photo]);
      expect(find.text('Page 1, $flaw'), findsOneWidget);
      expect(find.textContaining('La 1 est à refaire'), findsOneWidget);
      await bench.button('Retirer');
    }
    expect(find.text('Montre-moi ta feuille.'), findsOneWidget);
  });

  testWidgets('PHO-07 après la lecture : les doutes d’abord, puis l’écoute avec la photo', (
    tester,
  ) async {
    final bench = Bench(tester)
      ..pieces.photosCheckup = Checkup(
        [
          Doubt(
            kind: DoubtKind.rhythm,
            measure: 12,
            hand: Hand.right,
            found: Beat(3.5),
            expected: Beat(4),
          ),
        ],
        const [1, 9],
      );
    await bench.mount();
    await drop(bench, ['/p1.jpg', '/p2.jpg']);
    await bench.label('Lire les pages');
    await bench.settle();
    bench.pieces.job!.finish();
    await bench.settle();
    await bench.label('Vérifier le doute');
    await bench.settle();
    // La mesure 12 est sur la deuxième page.
    String photo() => tester.widget<PickedImage>(find.byType(PickedImage)).path;
    expect(photo(), '/p2.jpg');
    await bench.label('C’est bon comme ça');
    await bench.settle();
    bench.sound.played.clear();
    await bench.label('Écouter en suivant la photo');
    expect(photo(), '/p1.jpg');
    expect(find.text('Page 1, mesure 1 sur 16'), findsOneWidget);
    // À 70 %, une mesure dure 3,43 secondes.
    await bench.wait(const Duration(seconds: 30), image: 100);
    expect(find.text('Page 2, mesure 9 sur 16'), findsOneWidget);
    expect(photo(), '/p2.jpg');
    await bench.label('Cette note est fausse');
    await bench.settle();
    final v = bench.container.read(reviewProvider) as Verification;
    expect((v.doubt.kind, v.doubt.measure), (DoubtKind.reported, 9));
    await bench.label('C’est bon comme ça');
    await bench.settle();
    bench.sound.played.clear();
    await bench.label('Écouter en suivant la photo');
    await bench.wait(const Duration(seconds: 57), image: 100);
    expect(bench.sound.played, hasLength(81));
    expect(find.text('Tout est vérifié.'), findsOneWidget);
  });

  testWidgets('PHO-08 une photo illisible explique quoi changer et n’ajoute rien', (tester) async {
    final bench = Bench(tester);
    await bench.mount();
    await drop(bench, ['/p1.jpg']);
    await bench.label('Lire la page');
    await bench.settle();
    bench.pieces.job!.finish(FailureReason.unreadablePhoto);
    await bench.settle();
    expect(find.text('Là, je ne vois rien.'), findsOneWidget);
    expect(find.textContaining('Pose la feuille à plat'), findsOneWidget);
    expect(bench.pieces.cards, hasLength(1));
    await bench.compare('21-photo-illisible');
    // La page est toujours là, prête à être remplacée.
    await bench.label('Reprendre la photo');
    await bench.settle();
    expect(pages(tester), ['/p1.jpg']);
  });
}
