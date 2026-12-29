import 'package:tok_domain/tok_domain.dart';

/// Prépare une séance avec les réglages de l'utilisateur.
class PrepareSession {
  const PrepareSession(this._clock);
  final Clock _clock;

  /// Lève [SeanceImpossible] si la main choisie n'a rien à jouer.
  Session call(
    Piece piece, {
    required Passage passage,
    required Mode mode,
    required PlayedHands hands,
    required Speed speed,
    required Settings settings,
    int? measure,
    bool engravable = true,
  }) => Session(
    piece,
    SessionRequest(
      passage: passage,
      mode: mode,
      hands: hands,
      speed: speed,
      measure: measure,
      countIn: settings.countIn,
      wait: mode == Mode.take ? !settings.takeAtTempo : settings.wait,
      engravable: engravable,
    ),
    _clock,
  );
}

/// Fait entendre ce qui se passe dans une séance.
class PlayNotes {
  const PlayNotes(this._instrument);
  final Instrument _instrument;

  /// [intensites] rejoue une prise avec sa force, note par note.
  void call(
    List<GameEvent> events, {
    required bool metronome,
    Map<NoteId, Force> velocities = const {},
  }) {
    for (final e in events) {
      switch (e) {
        case TokPlayed(:final note):
          _instrument.playedTok(note.pitch, velocities[note.id] ?? Force.soft);
        case TokReleased(:final note):
          _instrument.releasedTok(note.pitch);
        case MetronomeBeat(:final first, :final countIn) when metronome || countIn != null:
          _instrument.beat(first: first);
        case _:
      }
    }
  }
}

/// Rend un changement de réglage audible tout de suite.
class ApplySettings {
  const ApplySettings(this._instrument, this._sound, this._pcKeyboard);
  final Instrument _instrument;
  final SoundOutput _sound;
  final MutableSource _pcKeyboard;

  void call(Settings before, Settings after) {
    _instrument.playerSound = after.tokSound;
    _pcKeyboard.active = after.pcKeyboard;
    if (before.volume != after.volume) _sound.adjust(after.volume);
    if (before.output != after.output) _sound.chooseOutput(after.output);
  }
}

/// Fait sonner ce que l'utilisateur joue, d'où que ça vienne. Le son part avant tout le reste.
class ListenToPlayer {
  ListenToPlayer(NoteSource source, Instrument instrument) {
    source.gestures.listen((gesture) {
      switch (gesture) {
        case NotePlayed(:final pitch, :final force, pressed: true):
          instrument.press(pitch, force);
        case NotePlayed(:final pitch):
          instrument.release(pitch);
        case PedalPlayed(:final pressed):
          instrument.pedal(pressed: pressed);
      }
    });
  }
}
