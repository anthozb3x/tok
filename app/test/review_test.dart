import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/features/review/review_view_model.dart';
import 'package:tok_app/features/piece/piece_state.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import 'screens_test.dart' show disc;
import 'support/bench.dart';
import 'support/fake_services.dart';

final missing = Doubt(
  kind: DoubtKind.rhythm,
  measure: 6,
  hand: Hand.right,
  found: Beat(3.5),
  expected: Beat(4),
  note: NoteId('n27'),
);

Bench benchWith(WidgetTester tester, List<Doubt> doubts) =>
    Bench(tester, pieces: [readOde().withCheckup(Checkup(doubts))]);

void main() {
  Verification verification(Bench b) => b.container.read(reviewProvider) as Verification;

  testWidgets('CTL-05 a doubtful passage can be played but not engraved, and the app says why', (
    tester,
  ) async {
    final bench = benchWith(tester, [missing]);
    await bench.openOde(passage: 2);
    expect(find.text('Une mesure est à vérifier avant de graver ce passage.'), findsOneWidget);
    await bench.label('Prise');
    await bench.playTake();
    expect(find.textContaining('je ne la grave pas'), findsOneWidget);
    expect(bench.progress.discs, isEmpty);
    await bench.label('Vérifier la mesure 6');
    await bench.settle();
    expect(find.text('Il manque un demi-temps.'), findsOneWidget);
    // A passage without doubt does get engraved.
    await bench.openWithoutRewind(passage: 1);
    await bench.label('Prise');
    await bench.playTake();
    expect(bench.progress.discs[odeId]!.engraved, 1);
  });

  testWidgets('CTL-05 a measure reported during the take keeps it from being engraved', (
    tester,
  ) async {
    final bench = Bench(tester);
    await bench.openOde(passage: 1);
    await bench.label('Prise');
    await bench.button('Cette note est fausse');
    await bench.playTake();
    expect(find.textContaining('je ne la grave pas'), findsOneWidget);
    expect(bench.progress.discs, isEmpty);
  });

  testWidgets('CTL-06 checking shows, plays and lets one confirm', (tester) async {
    final bench = benchWith(tester, [
      missing,
      Doubt(kind: DoubtKind.accidental, measure: 9, hand: Hand.left, note: NoteId('n44')),
    ]);
    await bench.openOde(passage: 2);
    await bench.button('Vérifier la mesure 6');
    await bench.settle();
    expect(find.text('Doute 1 sur 2, mesure 6, main droite'), findsOneWidget);
    expect(find.text('3,5 temps sur 4'), findsOneWidget);
    expect(find.text('Ta photo'), findsNothing);
    await bench.compare('18-verifier-une-mesure');
    bench.sound.played.clear();
    await bench.label('Écouter la mesure');
    await bench.wait(const Duration(seconds: 5), image: 50);
    expect(bench.sound.played.map((j) => j.$1), [43, 67, 65, 64, 62]);
    await bench.label('C’est bon comme ça');
    await bench.settle();
    expect(find.text('Cette altération m’étonne.'), findsOneWidget);
    expect(bench.pieces.opened[odeId]!.checkup.doubts.first.status, DoubtStatus.confirmed);
    await bench.label('C’est bon comme ça');
    await bench.settle();
    expect(find.text('Tout est vérifié.'), findsOneWidget);
    await bench.label('Au livre');
    await bench.settle();
    expect(bench.loaded.doubt, isNull);
  });

  testWidgets('CTL-06 the original photo is shown if it exists', (tester) async {
    final ode = readOde();
    final bench = Bench(
      tester,
      pieces: [
        OpenedPiece(
          id: ode.id,
          piece: ode.piece,
          drawings: ode.drawings,
          checkup: Checkup([missing]),
          photos: const ['/photos/1.jpg'],
        ),
      ],
    );
    await bench.openOde(passage: 2);
    await bench.button('Vérifier la mesure 6');
    await bench.settle();
    expect(find.text('Ta photo'), findsOneWidget);
    expect(tester.widget<PickedImage>(find.byType(PickedImage)).path, '/photos/1.jpg');
  });

  testWidgets('CTL-07 choose a note, play the right one and choose its duration', (tester) async {
    final bench = benchWith(tester, [missing]);
    await bench.openOde(passage: 2);
    await bench.button('Vérifier la mesure 6');
    await bench.settle();
    await bench.label('Corriger');
    // The note in question is already chosen.
    expect(verification(bench).draft!.note!.id.value, 'n27');
    await bench.compare('19-corriger-une-mesure');
    // The key of the "Annuler" label is a note like any other.
    await bench.play(47);
    expect(verification(bench).draft!.note!.pitch!.midi, 47);
    await tester.tap(find.byType(FigureButton).last);
    await tester.pump();
    await bench.button('Ajouter une note');
    await bench.play(65);
    await bench.label('Mettre un silence');
    await bench.button('Supprimer la note');
    await tester.tap(find.bySemanticsLabel('sol, noire'));
    await tester.pump();
    expect(verification(bench).draft!.chosen, 0);
    await bench.label('Valider la mesure');
    await bench.settle();
    final (measure, gestures) = bench.pieces.corrections.single;
    expect(measure, 6);
    expect(gestures.map((g) => g.runtimeType), [
      ChangeNote,
      ChangeNote,
      AddNote,
      ChangeNote,
      PutRest,
      DeleteNote,
    ]);
    expect(find.text('Tout est vérifié.'), findsOneWidget);
  });

  testWidgets('CTL-08 a correction erases the take of its passage and keeps the others', (
    tester,
  ) async {
    final bench = benchWith(tester, [missing])..progress.discs[odeId] = disc({1: 96, 2: 90, 4: 91});
    await bench.openOde(passage: 2);
    await bench.button('Vérifier la mesure 6');
    await bench.settle();
    await bench.label('Corriger');
    await bench.play(62);
    bench.pieces.correctionFailure = const ImportFailure(FailureReason.drawing);
    await bench.label('Valider la mesure');
    await bench.settle();
    // A failure keeps the draft and the takes.
    expect(find.textContaining('Je n’ai pas pu écrire'), findsOneWidget);
    expect(verification(bench).draft!.change, isTrue);
    expect(bench.progress.discs[odeId]!.engraved, 3);
    bench.pieces.correctionFailure = null;
    await bench.label('Valider la mesure');
    await bench.settle();
    expect(bench.progress.discs[odeId]!.grooves.keys, [1, 4]);
  });

  testWidgets('CTL-09 an edit can be undone, or a correction already written', (tester) async {
    final ode = readOde();
    final bench = Bench(
      tester,
      pieces: [
        OpenedPiece(
          id: ode.id,
          piece: ode.piece,
          drawings: ode.drawings,
          checkup: Checkup([missing]),
          corrected: true,
        ),
      ],
    );
    await bench.openOde(passage: 2);
    await bench.button('Vérifier la mesure 6');
    await bench.settle();
    await bench.label('Corriger');
    await bench.play(62);
    await bench.play(60);
    await bench.label('Annuler');
    expect(verification(bench).draft!.note!.pitch!.midi, 62);
    await bench.label('Annuler');
    expect(verification(bench).draft!.note!.pitch!.midi, 64);
    await bench.label('Retour');
    expect(verification(bench).draft, isNull);
    await bench.label('Corriger');
    await bench.play(62);
    await bench.label('Valider la mesure');
    await bench.settle();
    expect(bench.pieces.corrections, hasLength(1));
    await bench.label('Annuler la dernière correction');
    await bench.settle();
    expect(bench.pieces.corrections, isEmpty);
  });

  testWidgets('CTL-10 "Cette note est fausse" raises a doubt on the measure', (tester) async {
    final bench = Bench(tester);
    await bench.openOde(passage: 2);
    await bench.label('Écouter');
    await bench.wait(const Duration(seconds: 4), image: 100);
    await bench.button('Cette note est fausse');
    await bench.button('Cette note est fausse');
    final doubt = bench.pieces.opened[odeId]!.checkup.toVerify.single;
    expect((doubt.kind, doubt.measure), (DoubtKind.reported, 6));
    // Listening carries on.
    expect(bench.loaded.phase, isA<Playing>());
    await bench.label('À toi de jouer');
    for (final midi in [64, 64, 65, 67, 67, 65, 64, 62]) {
      await bench.play(midi);
    }
    await bench.wait(const Duration(seconds: 4), image: 100);
    await bench.button('Cette note est fausse');
    expect(find.textContaining('C’est noté, mesure 7.'), findsOneWidget);
    expect(bench.pieces.opened[odeId]!.checkup.toVerify, hasLength(2));
  });
}
