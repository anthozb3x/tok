import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/features/welcome/welcome_view_model.dart';
import 'package:tok_app/features/import/import_view_model.dart';
import 'package:tok_app/features/navigation/navigation_view_model.dart';
import 'package:tok_app/features/piece/guide_view_model.dart';
import 'package:tok_app/features/photo/photo_view_model.dart';
import 'package:tok_app/features/settings/update_view_model.dart';
import 'package:tok_app/features/repertoire/repertoire_view_model.dart';
import 'package:tok_design/translation.dart';
import 'package:tok_domain/tok_domain.dart';

import '../screens_test.dart' show disc;
import '../repertoire_test.dart' show odeCopy;
import 'bench.dart';
import 'fake_services.dart';

final doubt = Doubt(
  kind: DoubtKind.rhythm,
  measure: 6,
  hand: Hand.right,
  found: Beat(3.5),
  expected: Beat(4),
  note: NoteId('n27'),
);

/// A piece with a long title, photos and a doubt: the busiest case.
OpenedPiece loadedPiece() {
  final ode = odeCopy('charge', 'Sonate pour piano n° 14 en do dièse mineur, « Clair de lune »');
  return OpenedPiece(
    id: ode.id,
    piece: ode.piece,
    drawings: ode.drawings,
    checkup: Checkup([doubt], const [1, 9]),
    photos: const ['/p1.jpg', '/p2.jpg'],
  );
}

Bench loadedBench(WidgetTester tester, [String language = 'fr']) {
  final settings = const Settings(welcomeSeen: true, takeAtTempo: true);
  final bench = Bench(
    tester,
    settings: language == 'fr' ? settings : settings.speaking(Language.english),
    pieces: [readOde(), loadedPiece()],
  );
  bench.progress
    ..discs[odeId] = disc({1: 96, 2: 94, 3: 91})
    ..last = const PieceId('charge')
    ..played = const PlayTime().add(DateTime(2026, 12, 28), const Duration(minutes: 135));
  return bench;
}

const newVersion = NewVersion(
  version: Version(9, 0, 0),
  address: 'https://exemple/Tok-9.0.0.exe',
  size: 35000000,
  checksum: '',
);

/// Every screen of the app, and how to get there.
final Map<String, Future<void> Function(Bench)> allScreens = {
  '01 bienvenue': (b) => b.go(const WelcomeLocation()),
  '02 brancher': (b) async {
    b.take.unplug();
    b.container.read(welcomeProvider.notifier).redo(Stage.plugIn);
  },
  '03 régler': (b) async {
    b.container.read(welcomeProvider.notifier).redo(Stage.low);
    await b.play(36);
    await b.play(40);
  },
  '04 livre': (b) => b.openWithoutRewind(),
  '04 livre avec un doute': (b) async {
    await b.openWithoutRewind();
    await b.vm.open(const PieceId('charge'), passage: 2);
  },
  '05 écouter': (b) async {
    await b.openWithoutRewind();
    b.vm.listen();
    await b.wait(const Duration(seconds: 2), image: 100);
  },
  '05 écouter d’une traite': (b) async {
    await b.openWithoutRewind();
    b.vm.listenStraight();
    await b.wait(const Duration(seconds: 15), image: 100);
  },
  '06 apprendre': (b) async {
    await b.openWithoutRewind(passage: 2);
    b.vm.learn();
    await b.play(61);
  },
  '06 prise': (b) async {
    await b.openWithoutRewind(passage: 2);
    b.vm.take();
    await b.wait(const Duration(seconds: 1), image: 100);
  },
  '07 pause': (b) async {
    await b.openWithoutRewind();
    b.vm
      ..learn()
      ..pause();
  },
  '08 débranché': (b) async {
    await b.openWithoutRewind();
    b.vm.learn();
    b.take.unplug();
  },
  '09 prise ratée': (b) async {
    await b.openWithoutRewind(passage: 2);
    b.vm.take();
    await b.playTake(keep: (rank) => rank < 4 || rank > 7);
  },
  '09 passage appris': (b) async {
    await b.openWithoutRewind(passage: 2);
    b.vm.learn(measure: 6);
    for (final midi in [67, 65, 64, 62]) {
      await b.play(midi);
    }
    await b.wait(const Duration(seconds: 6), image: 100);
  },
  '09 prise retenue': (b) async {
    await b.openWithoutRewind();
    await b.vm.open(const PieceId('charge'), passage: 2);
    b.vm.take();
    await b.playTake();
  },
  '10 prise gravée': (b) async {
    await b.openWithoutRewind(passage: 2);
    b.vm.take();
    await b.playTake(keep: (rank) => rank > 1);
  },
  '10 prise gravée, guidée': (b) async {
    await b.openWithoutRewind();
    b.container.read(guideProvider.notifier).begin();
    b.vm.take();
    await b.playTake();
  },
  '09 prise ratée, guidée': (b) async {
    await b.openWithoutRewind();
    b.container.read(guideProvider.notifier).begin();
    b.vm.take();
    await b.playTake(keep: (rank) => rank > 7);
  },
  '11 tout est gravé': (b) async {
    await b.openWithoutRewind(passage: 4);
    b.vm.take();
    await b.playTake();
  },
  '12 répertoire vide': (b) async {
    b.pieces.cards.clear();
    await b.container.read(repertoireProvider.notifier).refresh();
  },
  '13 répertoire': (b) async {
    b.sound.state = SoundState.noOutput;
    b.progress.damaged = ['/x'];
    b.updater.published = newVersion;
    b.container.invalidate(updateVmProvider);
    b.container.read(repertoireProvider.notifier).next();
    await b.container.read(repertoireProvider.notifier).refresh();
  },
  '13 renommer': (b) async {
    b.container.read(repertoireProvider.notifier)
      ..next()
      ..rename();
  },
  '13 supprimer': (b) async {
    b.container.read(repertoireProvider.notifier)
      ..next()
      ..askToDelete();
  },
  '14 ajouter': (b) => b.go(const ImportLocation()),
  '14 déjà là': (b) => b.container.read(importProvider.notifier).propose('/ode.mxl'),
  '15 module photo': (b) async {
    b.module.installed = false;
    b.container.read(photoProvider.notifier).open();
  },
  '16 pages': (b) async {
    final photo = b.container.read(photoProvider.notifier)..open();
    await photo.add(['/1.jpg', '/2-sombre.jpg', '/3.jpg', '/4.jpg', '/5.jpg', '/6.jpg']);
  },
  '16 sans page': (b) async => b.container.read(photoProvider.notifier).open(),
  '17 lecture': (b) async {
    _import(b);
    await b.settle();
    b.pieces.job!.advance(3, 8);
  },
  '18 vérifier': (b) async {
    await b.openWithoutRewind();
    await b.vm.open(const PieceId('charge'), passage: 2);
    await b.settle();
    await b.button(tr('Check measure {0}', [6]));
  },
  '18 tout est vérifié': (b) async {
    await allScreens['18 vérifier']!(b);
    await b.settle();
    await b.label(tr('It’s fine as it is'));
  },
  '18 suivre la photo': (b) async {
    await allScreens['18 tout est vérifié']!(b);
    await b.settle();
    await b.label(tr('Listen along with the photo'));
  },
  '19 corriger': (b) async {
    await allScreens['18 vérifier']!(b);
    await b.settle();
    await b.label(tr('Correct it'));
  },
  '20 prêt': (b) async {
    _import(b);
    await b.settle();
    b.pieces.job!.finish();
  },
  '20 prêt, avec des doutes': (b) async {
    b.pieces.photosCheckup = Checkup([doubt]);
    _photo(b);
    await b.settle();
    b.pieces.job!.finish();
  },
  '21 photo illisible': (b) async {
    _photo(b);
    await b.settle();
    b.pieces.job!.finish(FailureReason.unreadablePhoto);
  },
  '21 fichier raté': (b) async {
    _import(b);
    await b.settle();
    b.pieces.job!.finish(FailureReason.unreadable);
  },
  '22 progrès': (b) => b.go(const ProgressLocation()),
  for (final page in SettingsPage.values)
    '${23 + page.index} réglages, ${page.title}': (b) => b.go(SettingsLocation(page)),
  '26 nouvelle version': (b) async {
    b.updater.published = newVersion;
    b.container.invalidate(updateVmProvider);
    await b.go(const SettingsLocation(SettingsPage.about));
    await b.settle();
    await b.button(tr('Update'));
    b.updater.finish(DownloadFailure.disc);
  },
  '26 licences': (b) => b.go(const LicensesLocation()),
};

void _import(Bench b) => b.container.read(importProvider.notifier).propose('/valse.mxl');
void _photo(Bench b) => b.container.read(importProvider.notifier).readPhotos(['/1.jpg']);

/// Opens a screen and lets it settle.
Future<Bench> openScreen(
  WidgetTester tester,
  String name, {
  Size window = const Size(1440, 900),
  double text = 1,
  String language = 'fr',
}) async {
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final bench = loadedBench(tester, language);
  await bench.mount(window: window);
  await bench.settle();
  await allScreens[name]!(bench);
  await bench.settle();
  // Animations finish; a running game carries on.
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  return bench;
}
