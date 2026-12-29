import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/features/navigation/navigation_view_model.dart';
import 'package:tok_app/features/settings/settings_view_model.dart';
import 'package:tok_app/features/welcome/welcome_view_model.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart';

import 'support/all_screens.dart';
import 'support/bench.dart';

/// Words that only French uses, to spot a text left untranslated.
final _frenchWord = RegExp(
  r'[àâçéèêëîïôûù«»]|\b(le|la|les|une|des|du|est|sur|pas|je|tu|ton|tes|avec|mesure|prise)\b',
  caseSensitive: false,
);

/// Names, not sentences: they are the same in every language.
const _names = ['Ode à la joie', 'Français', 'Sonate pour piano'];

Iterable<String> _texts(WidgetTester tester) sync* {
  for (final t in tester.widgetList<RichText>(find.byType(RichText))) {
    yield t.text.toPlainText();
  }
  for (final s in tester.widgetList<Semantics>(find.byType(Semantics))) {
    if (s.properties.label case final label?) yield label;
  }
  yield tester.widget<TokScreen>(find.byType(TokScreen)).title;
}

final french = readFrenchTexts();

void main() {
  group('LAN-02 every screen speaks English:', () {
    for (final screen in allScreens.keys.where((s) => !s.startsWith('26 licences'))) {
      testWidgets(screen, (tester) async {
        await openScreen(tester, screen, language: 'en');
        for (var text in _texts(tester)) {
          for (final name in _names) {
            text = text.replaceAll(name, '');
          }
          if (text.contains('Clair de lune')) continue;
          expect(text, isNot(matches(_frenchWord)));
        }
      });
    }
  });

  testWidgets('LAN-03 every text shown in French has its translation', (tester) async {
    Translation.missing.clear();
    for (final screen in allScreens.keys) {
      await openScreen(tester, screen);
      await tester.pumpWidget(const SizedBox());
    }
    expect(Translation.missing, isEmpty);
  });

  test('LAN-03 every text of the code is in the catalog, and nothing more', () {
    final code = [
      for (final folder in ['lib', '../packages/tok_design/lib', '../packages/tok_domain/lib'])
        for (final f in Directory(folder).listSync(recursive: true).whereType<File>())
          if (f.path.endsWith('.dart')) f.readAsStringSync(),
    ].join('\n');
    String written(String text) => text.replaceAll('\n', r'\n');
    for (final text in french.texts.keys) {
      expect(code.contains("'${written(text)}'"), isTrue, reason: 'no longer used: $text');
    }
    for (final m in RegExp(r"\btr\(\s*'([^']*)'").allMatches(code)) {
      expect(french.texts.keys.map(written), contains(m[1]));
    }
    for (final m in RegExp(r"\btrn\(\s*[\w.]+,\s*'([^']*)',\s*'([^']*)'").allMatches(code)) {
      expect(french.texts.keys.map(written), containsAll([m[1], m[2]]));
    }
  });

  test('LAN-03 a translation keeps the values of its text', () {
    Set<String> values(String t) => {for (final m in RegExp(r'\{\d\}').allMatches(t)) m[0]!};
    for (final MapEntry(:key, :value) in french.texts.entries) {
      expect(values(value), values(key), reason: key);
    }
  });

  test('LAN-04 plurals follow the language', () {
    addTearDown(() => Translation.use(null));
    String say(int n) => trn(n, '{0} passage engraved', '{0} passages engraved');
    Translation.use(french);
    expect([0, 1, 2].map(say), ['0 passage gravé', '1 passage gravé', '2 passages gravés']);
    Translation.use(null);
    expect([0, 1, 2].map(say), [
      '0 passages engraved',
      '1 passage engraved',
      '2 passages engraved',
    ]);
  });

  testWidgets('LAN-01 the app follows the system until a language is chosen', (tester) async {
    for (final (system, title) in [
      ('fr', 'Répertoire'),
      ('en', 'Repertoire'),
      ('de', 'Repertoire'),
    ]) {
      final bench = Bench(tester)..language = system;
      await bench.mount();
      await bench.go(const RepertoireLocation());
      expect(find.widgetWithText(ScreenTitle, title), findsOneWidget, reason: system);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('LAN-01 LAN-05 choosing a language applies at once and changes the note names', (
    tester,
  ) async {
    final bench = Bench(tester);
    await bench.mount();
    await bench.go(const SettingsLocation(SettingsPage.about));
    await bench.compare('26-reglages-a-propos');
    await tester.tap(find.text('English'));
    await bench.settle();
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Réglages'), findsNothing);
    final kept = bench.settingsRepository.kept;
    expect((kept.language, kept.names), (Language.english, NoteNames.english));

    await tester.tap(find.text('Français'));
    await bench.settle();
    expect(bench.container.read(settingsProvider).names, NoteNames.french);
  });

  testWidgets('LAN-05 notes are told in the language, even when none are written', (tester) async {
    final bench = Bench(
      tester,
      settings: const Settings(
        welcomeSeen: true,
        language: Language.english,
        names: NoteNames.none,
      ),
    );
    await bench.openOde(passage: 1);
    await bench.label('Learn');
    await bench.play(90);
    expect(find.text('Look for E.'), findsOneWidget);
    await bench.go(const SettingsLocation());
    expect(find.text('61, from low C to high C'), findsOneWidget);
    bench.container.read(welcomeProvider.notifier).redo(Stage.low);
    await bench.settle();
    await bench.play(38);
    expect(find.textContaining('The lowest one is D.'), findsOneWidget);
  });

  test('LAN-05 whoever chose not to write the note names keeps that choice', () {
    const settings = Settings(names: NoteNames.none);
    expect(settings.speaking(Language.english).names, NoteNames.none);
  });
}
