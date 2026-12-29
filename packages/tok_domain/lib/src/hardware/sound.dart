import '../play/play_values.dart';
import '../sheet/values.dart';

/// Une note qui sonne.
extension type const Voice(int id) {}

enum SoundState {
  ready(''),
  noOutput('Je ne trouve pas de sortie audio. Tu peux jouer, mais sans son.'),
  withoutBank('Les sons du piano sont introuvables. Réinstalle l’app pour les retrouver.');

  const SoundState(this.message);

  /// Une phrase pour l'utilisateur, vide si tout va bien.
  final String message;
}

/// La carte son. Sans elle, l'app marche en silence : aucune méthode ne lève d'exception.
abstract interface class SoundOutput {
  /// Charge tout en mémoire : plus rien n'est lu sur le disque ensuite.
  Future<SoundState> prepare();

  /// `null` si aucun son n'est possible.
  Voice? play(Pitch pitch, Force force);
  void release(Voice voice);

  /// Un clic de métronome.
  void beat({required bool first});

  /// De 0 à 1.
  void adjust(double volume);

  /// Le temps que la carte son garde en réserve avant de jouer.
  Duration get buffer;

  List<String> get outputs;
  Future<void> chooseOutput(String? name);
  Future<void> close();
}

/// Fait sonner ce que jouent l'utilisateur et Tok, avec la pédale.
class Instrument {
  Instrument(this._sound);

  final SoundOutput _sound;

  /// Faux avec « Mon piano » : le clavier de l'utilisateur a déjà son propre son.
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

  /// Avec la pédale, la note continue de sonner.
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
