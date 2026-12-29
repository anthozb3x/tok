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
  testWidgets('REP-01 les pochettes, le titre, le compositeur et la progression', (tester) async {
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
    // Seul le disque du morceau choisi dépasse de sa pochette.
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

  testWidgets('REP-03 un répertoire vide propose d’ajouter ou d’essayer l’Ode', (tester) async {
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

  testWidgets('REP-04 on choisit un fichier, ou on le dépose n’importe où', (tester) async {
    final bench = Bench(tester);
    await bench.mount();
    await bench.go(const ImportLocation());
    await bench.compare('14-ajouter-un-morceau');
    await tester.tap(find.byType(FormatCard).at(1));
    await bench.settle();
    // L'utilisateur a changé d'avis : rien ne bouge.
    expect(find.text('Dépose ton morceau.'), findsOneWidget);
    bench.picker.response = '/tmp/valse.mxl';
    await bench.label('Choisir un fichier');
    await bench.settle();
    expect(bench.picker.extensions, containsAll(['musicxml', 'mxl', 'mid']));
    expect(find.text('Je lis.'), findsOneWidget);
    bench.pieces.job!.cancel();
    await bench.settle();

    // Le dépôt marche depuis tous les écrans, même le livre.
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

  testWidgets('REP-05 l’avancement est réel, on annule ou on continue en fond', (tester) async {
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

  testWidgets('REP-06 « C’est prêt. » montre et laisse changer le titre', (tester) async {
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

  testWidgets('REP-07 un import raté dit pourquoi et n’ajoute rien', (tester) async {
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
      expect(find.textContaining(reason.message), findsOneWidget);
      expect(find.textContaining('Rien n’a été ajouté'), findsOneWidget);
      expect(bench.pieces.cards, hasLength(1));
      await bench.label('Choisir un autre fichier');
    }
  });

  testWidgets('REP-08 le même fichier propose de remplacer', (tester) async {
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
    // Les notes ont les mêmes id : la prise est toujours là.
    expect(bench.progress.discs[odeId]!.engraved, 1);
  });

  testWidgets('REP-09 renommer, puis supprimer après confirmation', (tester) async {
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
    // Il était ouvert : l'onglet Morceau ne le montre plus.
    await bench.go(const PieceLocation());
    expect(find.text('Rien sur le pupitre.'), findsOneWidget);
  });

  test('REP-10 une pochette ne change jamais, et toutes les formes servent', () {
    expect(sleeveOf(odeId), SleeveShape.sun);
    // Des valeurs écrites ici : si le calcul change, les pochettes des utilisateurs aussi.
    expect(sleeveOf(const PieceId('valse')), SleeveShape.round);
    expect(sleeveOf(const PieceId('lune')), SleeveShape.eye);
    expect({for (var i = 0; i < 60; i++) sleeveOf(PieceId('morceau-$i'))}, hasLength(6));
  });

  testWidgets('REP-12 avec 200 morceaux, seules les pochettes visibles existent', (tester) async {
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
    // Deux images par touche, sur une machine de test sans carte graphique.
    expect(stopwatch.elapsedMilliseconds / 80, lessThan(16));
    await tester.pumpAndSettle();
    expect(sleeves.evaluate().length, lessThan(12));
    await bench.pianoKey(LogicalKeyboardKey.arrowRight);
  });
}
