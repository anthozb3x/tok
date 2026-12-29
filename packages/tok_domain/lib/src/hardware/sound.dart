import '../play/play_values.dart';
import '../sheet/values.dart';

/// A sounding note.
extension type const Voice(int id) {}

enum SoundState {
  ready(''),
  noOutput('Je ne trouve pas de sortie audio. Tu peux jouer, mais sans son.'),
  withoutBank('Les sons du piano sont introuvables. Réinstalle l’app pour les retrouver.');

  const SoundState(this.message);

  /// A sentence for the user, empty if all is well.
  final String message;
}

/// The sound card. Without it, the app works silently: no method throws.
abstract interface class SoundOutput {
  /// Loads everything in memory: nothing is read from the disk afterwards.
  Future<SoundState> prepare();

  /// `null` if no sound is possible.
  Voice? play(Pitch pitch, Force force);
  void release(Voice voice);

  /// A metronome click.
  void beat({required bool first});

  /// From 0 to 1.
  void adjust(double volume);

  /// The time the sound card keeps in store before playing.
  Duration get buffer;

  List<String> get outputs;
  Future<void> chooseOutput(String? name);
  Future<void> close();
}

/// Sounds what the user and Tok play, with the pedal.
class Instrument {
  Instrument(this._sound);

  final SoundOutput _sound;

  /// False with "Mon piano": the user's keyboard already has its own sound.
  bool playerSound = true;

  final _player = <Pitch, Voice>{};
  final _sustained = <Voice>[];
  final _tok = <Pitch, Voice>{};
  bool _pedal = false;

  void press(Pitch pitch, Force force) {
    if (!playerSound) return;
    _release(_player.remove(pitch));
    final voice = _sound.play(pitch, force);
    if (voice != null) _player[pitch] = voice;
  }

  /// With the pedal, the note keeps sounding.
  void release(Pitch pitch) {
    final voice = _player.remove(pitch);
    if (voice != null && _pedal) {
      _sustained.add(voice);
    } else {
      _release(voice);
    }
  }

  void pedal({required bool pressed}) {
    _pedal = pressed;
    if (pressed) return;
    _sustained.forEach(_sound.release);
    _sustained.clear();
  }

  void playedTok(Pitch pitch, Force force) {
    _release(_tok.remove(pitch));
    final voice = _sound.play(pitch, force);
    if (voice != null) _tok[pitch] = voice;
  }

  void releasedTok(Pitch pitch) => _release(_tok.remove(pitch));

  void beat({required bool first}) => _sound.beat(first: first);

  void _release(Voice? voice) {
    if (voice != null) _sound.release(voice);
  }
}
