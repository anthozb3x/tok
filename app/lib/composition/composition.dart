import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:tok_application/tok_application.dart';
import 'package:tok_domain/tok_domain.dart';
import 'package:tok_infra/tok_infra.dart';

import '../shell/player_ambience.dart';
import '../features/language.dart';
import '../features/services.dart';
import '../version.dart';

/// Binds every interface to its real implementation. The only place that knows them all.
Future<List<Override>> compose({String? folder}) async {
  final data = folder ?? (await getApplicationSupportDirectory()).path;
  final clock = SystemClock();

  final settingsRepository = FileSettingsRepository(p.join(data, 'reglages.json'));
  final kept = await settingsRepository.read();
  // On the first launch, note names are those of the system's language.
  final settings = kept.welcomeSeen ? kept : kept.speaking(spokenLanguage(kept));

  final midi = UsbMidiInput(clock);
  final pc = PcKeyboard(clock)..active = settings.pcKeyboard;
  final screen = ScreenKeyboard(clock);
  final source = MergedSources([midi, pc, screen]);

  final sound = Piano();
  final instrument = Instrument(sound)..playerSound = settings.tokSound;
  // Plugged in before everything else: sound goes first.
  ListenToPlayer(source, instrument);

  final pieces = FolderPieceRepository(
    data,
    _atelier(),
    examples: const {'ode-a-la-joie': _readOde},
  );
  await pieces.installExamples();

  // The screen opens without waiting for sounds or keyboards.
  pc.open();
  unawaited(midi.open(preferred: settings.keyboard));
  final preparation = _prepareSound(sound, settings);

  return [
    clockProvider.overrideWithValue(clock),
    calendarProvider.overrideWithValue(const _SystemCalendar()),
    noteSourceProvider.overrideWithValue(source),
    midiInputProvider.overrideWithValue(midi),
    soundOutputProvider.overrideWithValue(sound),
    instrumentProvider.overrideWithValue(instrument),
    pcKeyboardProvider.overrideWithValue(pc),
    soundPreparationProvider.overrideWith((_) => preparation),
    settingsRepositoryProvider.overrideWithValue(settingsRepository),
    startSettingsProvider.overrideWithValue(settings),
    pieceRepositoryProvider.overrideWithValue(pieces),
    pickerProvider.overrideWithValue(const SystemPicker()),
    examinerProvider.overrideWithValue(const UiExaminer()),
    photoModuleProvider.overrideWithValue(
      DownloadedPhotoModule(
        data,
        await rootBundle.loadString('assets/module_photo.json'),
        // To try a module before publishing it.
        address: Platform.environment['TOK_MODULE_PHOTO'],
      ),
    ),
    updaterProvider.overrideWithValue(
      Platform.isWindows ? GithubUpdater(data, Version.read(tokVersion)!) : null,
    ),
    frenchProvider.overrideWithValue(
      readFrench(await rootBundle.loadString('assets/translations/fr.json')),
    ),
    openerProvider.overrideWithValue(const SystemOpener()),
    progressRepositoryProvider.overrideWithValue(FileProgressRepository(data)),
    mouseProvider.overrideWithValue((press: screen.press, release: screen.release)),
  ];
}

Future<SoundState> _prepareSound(SoundOutput sound, Settings settings) async {
  final state = await sound.prepare();
  sound.adjust(settings.volume);
  if (settings.output != null) await sound.chooseOutput(settings.output);
  return state;
}

/// The atelier shipped next to the app, or the repository's one during development.
AtelierProcess _atelier() {
  final executable = Platform.isWindows ? 'atelier.exe' : 'atelier';
  final book = p.join(p.dirname(Platform.resolvedExecutable), 'atelier', executable);
  if (File(book).existsSync()) return AtelierProcess([book]);
  final python = Platform.isWindows ? 'python' : 'python3';
  return AtelierProcess([python, '-m', 'atelier'], workingFolder: _repositoryAtelier());
}

String? _repositoryAtelier() {
  var here = Directory(p.dirname(Platform.resolvedExecutable));
  while (here.path != here.parent.path) {
    final candidate = p.join(here.path, 'atelier');
    if (File(p.join(candidate, 'atelier', '__main__.py')).existsSync()) return candidate;
    here = here.parent;
  }
  return null;
}

Future<Map<String, List<int>>> _readOde() async {
  const root = 'assets/morceaux/ode-a-la-joie';
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  return {
    for (final clef in manifest.listAssets().where((a) => a.startsWith('$root/')))
      clef.substring(root.length + 1): Uint8List.sublistView(await rootBundle.load(clef)),
  };
}

class _SystemCalendar implements Calendar {
  const _SystemCalendar();
  @override
  DateTime get today => DateTime.now();
}
