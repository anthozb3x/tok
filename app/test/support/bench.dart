import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/app_tok.dart';
import 'package:tok_app/shell/player_ambience.dart';
import 'package:tok_app/features/piece/piece_state.dart';
import 'package:tok_app/features/piece/piece_view_model.dart';
import 'package:tok_app/features/language.dart';
import 'package:tok_app/features/navigation/navigation_view_model.dart';
import 'package:tok_app/features/settings/settings_view_model.dart';
import 'package:tok_app/features/services.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import 'fake_services.dart';

/// The French the app ships.
Catalog readFrenchTexts() => readFrench(File('assets/translations/fr.json').readAsStringSync());

/// The whole app, with a fake keyboard, a fake sound and a clock moved by hand.
class Bench {
  Bench(
    this.tester, {
    List<OpenedPiece>? pieces,
    this.settings = const Settings(welcomeSeen: true, takeAtTempo: true),
  }) : pieces = InMemoryPieces(pieces ?? [readOde()]);

  /// The language of the system.
  String language = 'fr';

  final WidgetTester tester;
  final Settings settings;
  final InMemoryPieces pieces;
  final clock = FakeClock();
  final calendar = FakeCalendar();
  final take = FakeInput();
  final sound = FakeSound();
  final progress = InMemoryProgress();
  final settingsRepository = InMemorySettings();
  final picker = FakePicker();
  final pcKeyboard = FakePcKeyboard();
  final module = FakeModule();
  final updater = FakeUpdater();
  final opener = FakeOpener();
  late final source = FakeSource(clock);
  late ProviderContainer container;

  /// What is kept from one time to the next. In memory here, on disk in the end-to-end test.
  List<Override> get repositories => [
    settingsRepositoryProvider.overrideWithValue(settingsRepository),
    startSettingsProvider.overrideWithValue(settings),
    pieceRepositoryProvider.overrideWithValue(pieces),
    progressRepositoryProvider.overrideWithValue(progress),
  ];

  List<Override> get services => [
    clockProvider.overrideWithValue(clock),
    calendarProvider.overrideWithValue(calendar),
    noteSourceProvider.overrideWithValue(source),
    midiInputProvider.overrideWithValue(take),
    soundOutputProvider.overrideWithValue(sound),
    ...repositories,
    frenchProvider.overrideWithValue(readFrenchTexts()),
    pickerProvider.overrideWithValue(picker),
    pcKeyboardProvider.overrideWithValue(pcKeyboard),
    updaterProvider.overrideWithValue(updater),
    photoModuleProvider.overrideWithValue(module),
    examinerProvider.overrideWithValue(FakeExaminer()),
    soundPreparationProvider.overrideWith((_) => sound.prepare()),
    openerProvider.overrideWithValue(opener),
    mouseProvider.overrideWithValue((press: source.press, release: source.release)),
  ];

  Future<void> mount({Size window = const Size(1440, 900)}) async {
    tester.view
      ..physicalSize = window
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.localeTestValue = Locale(language);
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    container = ProviderContainer(overrides: services);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const AppTok()));
    await tester.pump();
  }

  Future<void> openOde({int? passage}) async {
    await mount();
    await openWithoutRewind(passage: passage);
  }

  Future<void> openWithoutRewind({int? passage}) async {
    container.read(navigationProvider.notifier).go(const PieceLocation());
    await vm.open(odeId, passage: passage);
    await tester.pump();
  }

  /// Changes the settings without relaunching the app.
  Future<void> adjust(Settings settings) async {
    container.read(settingsProvider.notifier).change((_) => settings);
    await tester.pump();
  }

  /// Lets whatever waits for a disk or a tool finish, without moving the clock.
  Future<void> settle() async {
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
  }

  Future<void> go(Location location) async {
    container.read(navigationProvider.notifier).go(location);
    await settle();
  }

  PieceViewModel get vm => container.read(pieceProvider.notifier);
  LoadedPiece get loaded => container.read(pieceProvider) as LoadedPiece;

  /// Lets time go by, frame by frame.
  Future<void> wait(Duration duration, {int image = 16}) async {
    for (var remaining = duration.inMilliseconds; remaining > 0; remaining -= image) {
      final steps = Duration(milliseconds: remaining < image ? remaining : image);
      clock.now += steps;
      await tester.pump(steps);
    }
  }

  /// A short key press, a moment later.
  Future<void> play(int midi, [Force force = Force.average]) async {
    await wait(const Duration(milliseconds: 4));
    source.press(midi, force);
    await tester.pump();
    source.release(midi);
  }

  Future<void> label(String text) async {
    await tester.tap(find.widgetWithText(KeyLabel, text));
    await tester.pump();
  }

  Future<void> button(String text) async {
    await tester.tap(find.widgetWithText(TokButton, text));
    await tester.pump();
  }

  Future<void> pianoKey(LogicalKeyboardKey pianoKey) async {
    await tester.sendKeyEvent(pianoKey);
    await tester.pump();
  }

  /// Plays a take that waits. [mistakes]: the notes searched for before being found.
  Future<void> playUnhurried({Set<int> mistakes = const {}}) async {
    final notes = loaded.piece
        .notesOf(loaded.passage)
        .where((n) => loaded.hands.includes(n.hand))
        .toList();
    for (final (rank, note) in notes.indexed) {
      await wait(const Duration(milliseconds: 1500), image: 100);
      if (mistakes.contains(rank)) await play(note.pitch.midi + 1);
      await play(note.pitch.midi);
    }
    await wait(const Duration(seconds: 6), image: 100);
  }

  /// Plays a take at tempo of the open passage. [keep] chooses the notes played.
  Future<void> playTake({bool Function(int rank)? keep}) async {
    final tempo = loaded.speed.de(loaded.piece.tempo);
    final initial = clock.now;
    final notes = loaded.piece
        .notesOf(loaded.passage)
        .where((n) => loaded.hands.includes(n.hand))
        .toList();
    for (final (rank, note) in notes.indexed) {
      final time = initial + tempo.duration(Beat(4) + (note.start - loaded.passage.start));
      await wait(time - clock.now, image: 100);
      if (!(keep?.call(rank) ?? true)) continue;
      source.press(note.pitch.midi);
      await tester.pump();
      source.release(note.pitch.midi);
    }
    await wait(tempo.duration(Beat(3)), image: 100);
  }

  /// Compares the screen to its picture, on Linux only as in tok_design.
  Future<void> compare(String name) async {
    if (Platform.isLinux) {
      await expectLater(find.byType(AppTok), matchesGoldenFile('images/$name.png'));
    } else {
      expect(find.byType(AppTok), findsOneWidget);
    }
  }
}

Finder toggle(String name) => find.byWidgetPredicate((w) => w is Toggle && w.name == name);
