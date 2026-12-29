import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/features/piece/piece_state.dart';
import 'package:tok_app/features/navigation/navigation_view_model.dart';
import 'package:tok_app/features/settings/settings_view_model.dart';
import 'package:tok_app/version.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;
import 'package:tok_infra/tok_infra.dart';

import 'support/bench.dart';

void main() {
  const pristine = Settings();

  testWidgets('REG-01 the first launch: welcome, plug in, set up, repertoire', (tester) async {
    final bench = Bench(tester, settings: pristine);
    await bench.mount();
    expect(find.text('Apprends un vrai morceau.'), findsOneWidget);
    await bench.compare('01-bienvenue');
    bench.take.unplug();
    await bench.label('Commencer');
    expect(find.text('Branche ton piano.'), findsOneWidget);
    await bench.compare('02-brancher-le-clavier');
    // Nothing to set up while nothing is plugged in.
    await bench.label('C’est branché');
    expect(find.text('Branche ton piano.'), findsOneWidget);
    bench.take.plugIn();
    await tester.pump();
    expect(find.text('Clavier A est prêt.'), findsOneWidget);
    await bench.label('C’est branché');
    await bench.play(36);
    expect(find.text('Et la plus aiguë ?'), findsOneWidget);
    await bench.compare('03-regler-le-clavier');
    await bench.play(96);
    expect(find.text('Répertoire'), findsWidgets);
    expect(bench.settingsRepository.kept.welcomeSeen, isTrue);
  });

  testWidgets('REG-01 every stage can be skipped', (tester) async {
    for (final path in [
      ['Aller au répertoire'],
      ['Commencer', 'Jouer sans clavier'],
      ['Commencer', 'C’est branché', 'Passer le réglage'],
    ]) {
      final bench = Bench(tester, settings: pristine);
      await bench.mount();
      for (final label in path) {
        await bench.label(label);
      }
      expect(bench.settingsRepository.kept.welcomeSeen, isTrue);
      expect(bench.settingsRepository.kept.range, KeyboardRange.complete);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('REG-02 two keys give the range, and the app shows no more', (tester) async {
    final bench = Bench(tester);
    await bench.mount();
    await bench.go(const SettingsLocation());
    await bench.button('Refaire le réglage');
    await bench.play(48);
    await bench.play(50);
    expect(find.textContaining('trop près'), findsOneWidget);
    await bench.play(84);
    // Redone from the settings, it goes back there.
    expect(find.text('37, du do grave au do aigu'), findsOneWidget);
    await tester.pumpAndSettle();
    final span = tester.widget<DrawnKeyboard>(find.byType(DrawnKeyboard)).span;
    expect((span.first, span.last), (48, 84));
  });

  testWidgets('REG-03 a passage off the keyboard is announced before playing', (tester) async {
    final bench = Bench(
      tester,
      settings: Settings(welcomeSeen: true, range: KeyboardRange(Pitch(65), Pitch(96))),
    );
    await bench.openOde();
    expect(find.textContaining('Ton clavier est trop court'), findsOneWidget);
    await bench.adjust(const Settings(welcomeSeen: true));
    expect(find.textContaining('Ton clavier est trop court'), findsNothing);
  });

  testWidgets('REG-04 the keyboard settings', (tester) async {
    final bench = Bench(tester);
    await bench.mount();
    bench.take.keyboards = const [MidiKeyboard('a', 'Clavier A'), MidiKeyboard('b', 'Clavier B')];
    await tester.tap(find.bySemanticsLabel('Réglages'));
    await tester.pump();
    await bench.compare('23-reglages-clavier');
    bench.take.plugIn();
    bench.take.keyboards = const [MidiKeyboard('a', 'Clavier A'), MidiKeyboard('b', 'Clavier B')];
    await tester.tap(toggle('Clavier du PC'));
    await tester.pump();
    expect(bench.pcKeyboard.active, isFalse);
    await bench.button('Mesurer');
    expect(find.textContaining('Joue une touche.'), findsOneWidget);
    await bench.play(60);
    expect(find.text('6 ms dans Tok, avant ta carte son'), findsOneWidget);
    await bench.button('Changer');
    expect(find.text('Branche ton piano.'), findsNothing);
  });

  testWidgets('REG-05 the sound settings', (tester) async {
    final bench = Bench(tester);
    await bench.mount();
    await bench.go(const SettingsLocation(SettingsPage.sound));
    await bench.compare('24-reglages-son');
    await tester.tap(find.text('Mon piano'));
    await tester.pump();
    final cursor = find.byType(TokCursor);
    await tester.tapAt(tester.getTopLeft(cursor) + const Offset(17, 17));
    await tester.tap(toggle('Métronome'));
    await tester.pump();
    await bench.button('Celle du système');
    expect(find.text('Haut-parleurs'), findsOneWidget);
    expect((bench.sound.volume, bench.sound.output), (0, 'Haut-parleurs'));
    final kept = bench.settingsRepository.kept;
    expect((kept.tokSound, kept.volume, kept.metronome), (false, 0, true));
    // "Mon piano": Tok no longer plays the user's notes.
    expect(bench.container.read(settingsProvider).tokSound, isFalse);
    // The metronome is heard from the next listening on.
    await bench.openWithoutRewind();
    await bench.label('Écouter');
    await bench.wait(const Duration(milliseconds: 900));
    expect(bench.sound.clicks, [true, false]);
  });

  testWidgets('REG-05 a sound breakdown is explained', (tester) async {
    final bench = Bench(tester)..sound.state = SoundState.noOutput;
    await bench.mount();
    await bench.settle();
    await bench.button('Pas de son. Pourquoi ?');
    await bench.settle();
    expect(find.text(tr(SoundState.noOutput.message)), findsOneWidget);
  });

  testWidgets('REG-06 the playing settings', (tester) async {
    final bench = Bench(tester, settings: const Settings(welcomeSeen: true));
    await bench.mount();
    await bench.go(const SettingsLocation(SettingsPage.game));
    await bench.compare('25-reglages-jeu');
    await tester.tap(find.text('C D E'));
    await tester.tap(find.text('100 %'));
    await tester.tap(toggle('Décompte'));
    await tester.tap(toggle('M’attendre'));
    await tester.tap(toggle('Prise au tempo'));
    await tester.pump();
    await bench.openWithoutRewind();
    expect(bench.loaded.speed.percent, 100);
    await bench.label('Prise');
    // Without a count-in, the first note is there at once.
    expect(bench.vm.position, 0);
    bench.vm.atBook();
    await tester.pump();
    await bench.label('Apprendre');
    expect(find.text('E'), findsWidgets);
    await bench.wait(const Duration(seconds: 2), image: 100);
    expect((bench.loaded.phase as Playing).missed, isNotEmpty);
  });

  testWidgets('REG-07 about: version, code, data, credits and licenses', (tester) async {
    final bench = Bench(tester);
    await bench.mount();
    await bench.go(const SettingsLocation(SettingsPage.about));
    await bench.compare('26-reglages-a-propos');
    expect(find.textContaining('Version $tokVersion.'), findsOneWidget);
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: $tokVersion+'));
    await bench.button('Voir le code');
    await bench.button('Ouvrir le dossier');
    expect(bench.opener.opened, [sourceCodeUrl, '/donnees']);
    for (final credit in ['Alexander Holm', 'Verovio']) {
      expect(find.textContaining(credit), findsOneWidget);
    }
    await bench.button('Tout lire');
    expect(find.text('Merci à eux.'), findsOneWidget);
    await bench.pianoKey(LogicalKeyboardKey.escape);
    expect(find.text('Tes données'), findsOneWidget);
  });

  test('REG-08 the settings stay after a restart', () async {
    final tmp = Directory.systemTemp.createTempSync('tok');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final path = '${tmp.path}/reglages.json';
    await FileSettingsRepository(path).keep(
      Settings(
        keyboard: 'b',
        range: KeyboardRange(Pitch(21), Pitch(108)),
        pcKeyboard: false,
        tokSound: false,
        volume: 0.3,
        metronome: true,
        output: 'Casque',
        names: NoteNames.none,
        startTempo: Speed(100),
        countIn: false,
        wait: false,
        takeAtTempo: true,
        reducedMotion: false,
        welcomeSeen: true,
        checkForUpdates: false,
        language: Language.english,
      ),
    );
    final r = await FileSettingsRepository(path).read();
    expect((r.keyboard, r.range.keys, r.pcKeyboard, r.tokSound), ('b', 88, false, false));
    expect((r.volume, r.metronome, r.output, r.names), (0.3, true, 'Casque', NoteNames.none));
    expect((r.startTempo.percent, r.countIn, r.wait), (100, false, false));
    expect((r.reducedMotion, r.welcomeSeen, r.takeAtTempo), (false, true, true));
    expect((r.checkForUpdates, r.language), (false, Language.english));
  });

  testWidgets('REG-09 "reduced motion" follows the system until a choice is made', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final bench = Bench(tester);
    await bench.mount();
    await bench.go(const SettingsLocation(SettingsPage.game));
    bool active() => tester.widget<Toggle>(toggle('Moins d’animations')).active;
    expect(active(), isTrue);
    expect(bench.settingsRepository.kept.reducedMotion, isNull);
    await tester.tap(toggle('Moins d’animations'));
    await tester.pump();
    expect(active(), isFalse);
    expect(bench.settingsRepository.kept.reducedMotion, isFalse);
  });
}
