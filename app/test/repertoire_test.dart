import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/features/piece/piece_state.dart';
import 'package:tok_app/features/navigation/navigation_view_model.dart';
import 'package:tok_app/features/repertoire/sleeves.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import 'screens_test.dart' show disc;
import 'support/bench.dart';
import 'support/fake_services.dart';

OpenedPiece odeCopy(String id, String title) {
  final ode = readOde();
  final m = ode.piece;
  return OpenedPiece(
    id: PieceId(id),
    drawings: ode.drawings,
    piece: Piece(
      title: title,
      composer: 'Anonyme',
      tempo: m.tempo,
      measures: m.measures,
      notes: m.notes,
    ),
  );
}

Finder sleeves = find.byType(Sleeve);

void main() {
  testWidgets('REP-01 the sleeves, the title, the composer and the progress', (tester) async {
    final bench = Bench(
      tester,
      pieces: [
        readOde(),
        for (final t in ['Prélude', 'Lune', 'Valse', 'Étude']) odeCopy(t.toLowerCase(), t),
      ],
    )..progress.discs[odeId] = disc({1: 96});
    await bench.mount();
    await tester.pumpAndSettle();
    expect(sleeves, findsNWidgets(5));
    expect(find.text('Ode à la joie'), findsOneWidget);
    expect(find.text('Ludwig van Beethoven. 1 passage sur 4'), findsOneWidget);
    // Only the disc of the chosen piece sticks out of its sleeve.
    double exceeds(int i) =>
        tester.getTopLeft(sleeves.at(i)).dy - tester.getTopLeft(find.byType(DrawnDisc).at(i)).dy;
    expect(exceeds(0), 60);
    expect(exceeds(1), lessThan(0));
    await bench.compare('13-repertoire');
    await bench.label('Suivant');
    await tester.pumpAndSettle();
    expect(exceeds(1), 60);
    expect(find.text('Anonyme. Pas commencé'), findsOneWidget);
    await bench.pianoKey(LogicalKeyboardKey.arrowLeft);
    await bench.label('Ouvrir');
    await bench.settle();
    expect(bench.loaded.piece.title, 'Ode à la joie');
  });

  testWidgets('REP-03 an empty repertoire offers to add a piece or to try the Ode', (tester) async {
    final bench = Bench(tester, pieces: const []);
    await bench.mount();
    await bench.settle();
    expect(find.text('Silence radio.'), findsOneWidget);
    await bench.compare('12-repertoire-vide');
    await tester.tap(find.byType(AddSleeve));
    await bench.settle();
    expect(find.text('Dépose ton morceau.'), findsOneWidget);
    await bench.label('Au répertoire');
    await bench.label('Essayer l’Ode à la joie');
    await bench.settle();
    expect(bench.loaded.piece.title, 'Ode à la joie');
  });

  testWidgets('REP-04 a file is chosen, or dropped anywhere', (tester) async {
    final bench = Bench(tester);
    await bench.mount();
    await bench.go(const ImportLocation());
    await bench.compare('14-ajouter-un-morceau');
    await tester.tap(find.byType(FormatCard).at(1));
    await bench.settle();
    // The user changed their mind: nothing moves.
    expect(find.text('Dépose ton morceau.'), findsOneWidget);
    bench.picker.response = '/tmp/valse.mxl';
    await bench.label('Choisir un fichier');
    await bench.settle();
    expect(bench.picker.extensions, containsAll(['musicxml', 'mxl', 'mid']));
    expect(find.text('Je lis.'), findsOneWidget);
    bench.pieces.job!.cancel();
    await bench.settle();

    // Dropping works from every screen, even the book.
    await bench.vm.open(odeId);
    await bench.go(const PieceLocation());
    final zone = tester.widget<DropTarget>(find.byType(DropTarget));
    zone.onDragDone!(
      DropDoneDetails(
        files: [DropItemFile('/tmp/valse.mid')],
        localPosition: Offset.zero,
        globalPosition: Offset.zero,
      ),
    );
    await bench.settle();
    expect(find.text('Je lis.'), findsOneWidget);
    bench.pieces.job!.finish();
    await bench.settle();
  });

  testWidgets('REP-05 the progress is real, one can cancel or carry on in the background', (
    tester,
  ) async {
    final bench = Bench(tester);
    await bench.mount();
    await bench.go(const ImportLocation());
    bench.picker.response = '/tmp/valse.mxl';
    await bench.label('Choisir un fichier');
    await bench.settle();
    bench.pieces.job!.advance(5, 8);
    await bench.settle();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('5 sur 8'), findsOneWidget);
    expect(tester.widget<SheetBeingRead>(find.byType(SheetBeingRead)).progress, 0.6625);
    await bench.compare('17-lecture-en-cours');
    await bench.label('Annuler');
    await bench.settle();
    expect(find.text('Dépose ton morceau.'), findsOneWidget);

    await bench.label('Choisir un fichier');
    await bench.settle();
    await bench.label('Continuer en fond');
    expect(find.text('Répertoire'), findsWidgets);
    bench.pieces.job!.advance(4, 8);
    await bench.settle();
    expect(find.text('Je lis ton morceau, 55 %'), findsOneWidget);
    bench.pieces.job!.finish();
    await bench.settle();
    await bench.settle();
    await bench.button('Ton morceau est prêt');
    expect(find.text('C’est prêt.'), findsOneWidget);
  });

  testWidgets('REP-06 "C’est prêt." shows the title and lets it be changed', (tester) async {
    final bench = Bench(tester);
    await bench.mount();
    await bench.go(const ImportLocation());
    bench.picker.response = '/tmp/valse.mxl';
    await bench.label('Choisir un fichier');
    await bench.settle();
    bench.pieces.job!.finish();
    await bench.settle();
    await bench.settle();
    for (final (number, word) in [('16', 'mesures'), ('4', 'passages'), ('2', 'mains')]) {
      expect(find.text(number), findsOneWidget);
      expect(find.text(word), findsOneWidget);
    }
    await bench.compare('20-morceau-pret');
    await tester.enterText(find.byType(EditableText).first, 'Valse du dimanche');
    await tester.enterText(find.byType(EditableText).last, 'Moi');
    await bench.label('Jouer le passage 1');
    await bench.settle();
    final card = bench.pieces.cards[const PieceId('valse')]!;
    expect((card.title, card.composer), ('Valse du dimanche', 'Moi'));
    expect(bench.loaded.number, 1);
    expect(bench.loaded.phase, isA<AtBook>());
  });

  testWidgets('TRA-13 "C’est prêt." plays the whole piece', (tester) async {
    final bench = Bench(tester);
    await bench.mount();
    await bench.go(const ImportLocation());
    bench.picker.response = '/tmp/valse.mxl';
    await bench.label('Choisir un fichier');
    await bench.settle();
    bench.pieces.job!.finish();
    await bench.settle();
    await bench.settle();
    await bench.label('Tout écouter');
    await bench.settle();
    expect(bench.loaded.desk.open.id, const PieceId('valse'));
    await bench.wait(const Duration(seconds: 56), image: 100);
    expect(bench.loaded.number, 4);
    expect(bench.sound.played, hasLength(81));
  });

  testWidgets('REP-07 a failed import says why and adds nothing', (tester) async {
    final bench = Bench(tester);
    await bench.mount();
    await bench.go(const ImportLocation());
    for (final (file, reason) in [
      ('/tmp/a.pdf', FailureReason.unknownFormat),
      ('/tmp/a.mid', FailureReason.noNote),
    ]) {
      bench.picker.response = file;
      await bench.label('Choisir un fichier');
      await bench.settle();
      if (reason == FailureReason.noNote) bench.pieces.job!.finish(reason);
      await bench.settle();
      expect(find.textContaining(tr(reason.message)), findsOneWidget);
      expect(find.textContaining('Rien n’a été ajouté'), findsOneWidget);
      expect(bench.pieces.cards, hasLength(1));
      await bench.label('Choisir un autre fichier');
    }
  });

  testWidgets('REP-08 the same file offers to replace', (tester) async {
    final bench = Bench(tester)..progress.discs[odeId] = disc({1: 96});
    await bench.mount();
    await bench.go(const ImportLocation());
    bench.picker.response = '/tmp/ode.musicxml';
    await bench.label('Choisir un fichier');
    await bench.settle();
    expect(find.text('Tu l’as déjà.'), findsOneWidget);
    await bench.label('Remplacer');
    await bench.settle();
    expect(bench.pieces.replaced, odeId.value);
    bench.pieces.job!.finish();
    await bench.settle();
    await bench.settle();
    // The notes have the same ids: the take is still there.
    expect(bench.progress.discs[odeId]!.engraved, 1);
  });

  testWidgets('REP-09 rename, then delete after confirming', (tester) async {
    final bench = Bench(tester)..progress.discs[odeId] = disc({1: 96});
    await bench.openOde();
    await bench.go(const RepertoireLocation());
    await bench.button('Renommer');
    await tester.enterText(find.byType(EditableText).first, 'Hymne');
    await bench.label('Garder ce nom');
    await bench.settle();
    expect(find.text('Hymne'), findsOneWidget);
    await bench.button('Supprimer');
    expect(find.textContaining('« Hymne »'), findsOneWidget);
    await bench.label('Le garder');
    expect(bench.pieces.cards, hasLength(1));
    await bench.button('Supprimer');
    await bench.label('Le supprimer');
    await bench.settle();
    expect(find.text('Silence radio.'), findsOneWidget);
    expect(bench.progress.discs, isEmpty);
    // It was open: the Piece tab no longer shows it.
    await bench.go(const PieceLocation());
    expect(find.text('Rien sur le pupitre.'), findsOneWidget);
  });

  test('REP-10 a sleeve never changes, and every shape is used', () {
    expect(sleeveOf(odeId), SleeveShape.sun);
    // Values written here: if the computation changes, so do the users' sleeves.
    expect(sleeveOf(const PieceId('valse')), SleeveShape.round);
    expect(sleeveOf(const PieceId('lune')), SleeveShape.eye);
    expect({for (var i = 0; i < 60; i++) sleeveOf(PieceId('morceau-$i'))}, hasLength(6));
  });

  testWidgets('REP-12 with 200 pieces, only the visible sleeves exist', (tester) async {
    final ode = readOde();
    final bench = Bench(
      tester,
      pieces: [
        for (var i = 0; i < 200; i++)
          OpenedPiece(id: PieceId('m$i'), piece: ode.piece, drawings: ode.drawings),
      ],
    );
    await bench.mount();
    await tester.pumpAndSettle();
    expect(sleeves.evaluate().length, lessThan(12));
    final stopwatch = Stopwatch()..start();
    for (var i = 0; i < 40; i++) {
      await bench.pianoKey(LogicalKeyboardKey.arrowRight);
      await tester.pump(const Duration(milliseconds: 16));
    }
    // Two frames per key, on a test machine without a graphics card.
    expect(stopwatch.elapsedMilliseconds / 80, lessThan(16));
    await tester.pumpAndSettle();
    expect(sleeves.evaluate().length, lessThan(12));
    await bench.pianoKey(LogicalKeyboardKey.arrowRight);
  });
}
