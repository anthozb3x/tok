import 'package:meta/meta.dart';

import '../play/play_values.dart';
import '../hardware/gestures.dart';
import '../sheet/values.dart';

/// The user's preferences.
@immutable
class Settings {
  const Settings({
    this.keyboard,
    this.range = KeyboardRange.complete,
    this.pcKeyboard = true,
    this.tokSound = true,
    this.volume = 0.7,
    this.metronome = false,
    this.output,
    this.names = NoteNames.french,
    this.startTempo = Speed.initial,
    this.countIn = true,
    this.wait = true,
    this.takeAtTempo = false,
    this.reducedMotion,
    this.welcomeSeen = false,
    this.checkForUpdates = true,
  });

  /// The `id` of the chosen MIDI keyboard.
  final String? keyboard;
  final KeyboardRange range;
  final bool pcKeyboard;

  /// False: the user's piano already makes the sound.
  final bool tokSound;
  final double volume;
  final bool metronome;

  /// The name of the audio output, or `null` for the system's.
  final String? output;
  final NoteNames names;
  final Speed startTempo;
  final bool countIn;
  final bool wait;

  /// A take does not wait: every note is played on time.
  final bool takeAtTempo;

  /// `null` until the user chooses: we follow the system.
  final bool? reducedMotion;
  final bool welcomeSeen;

  /// Ask GitHub, at launch, whether there is a newer version.
  final bool checkForUpdates;

  /// The next audio output, then the system's.
  Settings nextOutput(List<String> outputs) {
    final rank = output == null ? 0 : outputs.indexOf(output!) + 1;
    return copy(output: () => outputs.elementAtOrNull(rank));
  }

  Settings copy({
    String? keyboard,
    KeyboardRange? range,
    bool? pcKeyboard,
    bool? tokSound,
    double? volume,
    bool? metronome,
    String? Function()? output,
    NoteNames? names,
    Speed? startTempo,
    bool? countIn,
    bool? wait,
    bool? takeAtTempo,
    bool? reducedMotion,
    bool? welcomeSeen,
    bool? checkForUpdates,
  }) => Settings(
    keyboard: keyboard ?? this.keyboard,
    range: range ?? this.range,
    pcKeyboard: pcKeyboard ?? this.pcKeyboard,
    tokSound: tokSound ?? this.tokSound,
    volume: volume ?? this.volume,
    metronome: metronome ?? this.metronome,
    output: output == null ? this.output : output(),
    names: names ?? this.names,
    startTempo: startTempo ?? this.startTempo,
    countIn: countIn ?? this.countIn,
    wait: wait ?? this.wait,
    takeAtTempo: takeAtTempo ?? this.takeAtTempo,
    reducedMotion: reducedMotion ?? this.reducedMotion,
    welcomeSeen: welcomeSeen ?? this.welcomeSeen,
    checkForUpdates: checkForUpdates ?? this.checkForUpdates,
  );
}

/// Keeps the preferences from one time to the next.
abstract interface class SettingsRepository {
  /// The kept settings, or the initial ones if nothing can be read.
  Future<Settings> read();
  Future<void> keep(Settings settings);
}
