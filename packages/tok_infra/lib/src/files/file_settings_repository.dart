import 'package:tok_domain/tok_domain.dart';

import 'json_file.dart';
import 'saved_names.dart';

/// The settings in `reglages.json`. An unreadable value goes back to the initial one.
class FileSettingsRepository implements SettingsRepository {
  FileSettingsRepository(String path) : _file = JsonFile(path);

  final JsonFile _file;

  @override
  Future<Settings> read() async {
    final Object? read;
    try {
      read = await _file.read();
    } on FormatException {
      await _file.putAside();
      return const Settings();
    }
    if (read is! Map<String, dynamic>) return const Settings();
    final fields = read;
    T? value<T>(String clef) => switch (fields[clef]) {
      final T v => v,
      _ => null,
    };
    const fallback = Settings();
    return Settings(
      keyboard: value('clavier'),
      range: _range(value('grave'), value('aigue')),
      pcKeyboard: value('clavierDuPc') ?? fallback.pcKeyboard,
      tokSound: value('sonDeTok') ?? fallback.tokSound,
      volume: (value<num>('volume') ?? fallback.volume).clamp(0, 1).toDouble(),
      metronome: value('metronome') ?? fallback.metronome,
      output: value('sortie'),
      names: savedNoteNames.read(fields['noms']) ?? fallback.names,
      startTempo: _speed(value('tempoDeDepart')),
      countIn: value('decompte') ?? fallback.countIn,
      wait: value('attendre') ?? fallback.wait,
      checkForUpdates: value('chercherMisesAJour') ?? fallback.checkForUpdates,
      language: savedLanguage.read(fields['langue']),
      takeAtTempo: value('priseAuTempo') ?? fallback.takeAtTempo,
      reducedMotion: value('moinsDAnimations'),
      welcomeSeen: value('accueilVu') ?? fallback.welcomeSeen,
    );
  }

  KeyboardRange _range(int? low, int? high) {
    if (low == null || high == null) return KeyboardRange.complete;
    try {
      return KeyboardRange(Pitch(low), Pitch(high));
      // An impossible range in the file goes back to the initial one.
      // ignore: avoid_catching_errors
    } on ArgumentError {
      return KeyboardRange.complete;
    }
  }

  Speed _speed(int? percent) =>
      percent == null || percent < Speed.min || percent > Speed.max || percent % Speed.steps != 0
      ? Speed.initial
      : Speed(percent);

  @override
  Future<void> keep(Settings r) => _file.write({
    'version': 1,
    'clavier': r.keyboard,
    'grave': r.range.low.midi,
    'aigue': r.range.high.midi,
    'clavierDuPc': r.pcKeyboard,
    'sonDeTok': r.tokSound,
    'volume': r.volume,
    'metronome': r.metronome,
    'sortie': r.output,
    'noms': savedNoteNames[r.names],
    'tempoDeDepart': r.startTempo.percent,
    'decompte': r.countIn,
    'attendre': r.wait,
    'chercherMisesAJour': r.checkForUpdates,
    'langue': savedLanguage[r.language],
    'priseAuTempo': r.takeAtTempo,
    'moinsDAnimations': r.reducedMotion,
    'accueilVu': r.welcomeSeen,
  });
}
