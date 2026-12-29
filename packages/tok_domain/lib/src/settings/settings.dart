import 'package:meta/meta.dart';

import '../play/play_values.dart';
import '../hardware/gestures.dart';
import '../sheet/values.dart';

/// Les préférences de l'utilisateur.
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

  /// L'`id` du clavier MIDI choisi.
  final String? keyboard;
  final KeyboardRange range;
  final bool pcKeyboard;

  /// Faux : le piano de l'utilisateur fait déjà le son.
  final bool tokSound;
  final double volume;
  final bool metronome;

  /// Le nom de la sortie audio, ou `null` pour celle du système.
  final String? output;
  final NoteNames names;
  final Speed startTempo;
  final bool countIn;
  final bool wait;

  /// Une prise n'attend pas : chaque note se joue à son heure.
  final bool takeAtTempo;

  /// `null` tant que l'utilisateur n'a rien choisi : on suit le système.
  final bool? reducedMotion;
  final bool welcomeSeen;

  /// Demander à GitHub, au lancement, s'il existe une version plus récente.
  final bool checkForUpdates;

  /// La sortie audio d'après, puis celle du système.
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

/// Garde les préférences d'une fois à l'autre.
abstract interface class SettingsRepository {
  /// Les réglages gardés, ou ceux de départ si rien n'est lisible.
  Future<Settings> read();
  Future<void> keep(Settings settings);
}
