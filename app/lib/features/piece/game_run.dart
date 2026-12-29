import 'package:tok_application/tok_application.dart';
import 'package:tok_domain/tok_domain.dart';

import 'piece_state.dart';
import 'play_tracking.dart';

/// What was asked for, to start it over. [from] is the passage a run straight through left from.
typedef GameOrder = ({Mode mode, int? measure, int? from, bool asEngraved});

/// A session being played: what is heard of it, and what the screen shows of it.
class GameRun {
  GameRun(this._session, Piece piece, this._clock, this._playNotes, {this.velocities = const {}})
    : _tracking = PlayTracking(piece, _session.request);

  final Session _session;
  final Clock _clock;
  final PlayNotes _playNotes;
  final PlayTracking _tracking;

  /// The force of each note when replaying a take.
  final Map<NoteId, Force> velocities;

  Duration _since = Duration.zero;

  Mode get mode => _session.request.mode;
  bool get straight => _session.request.straight;

  /// Where the music is, in quarter notes.
  double get position => _session.position;

  /// What the screen shows before the first event.
  Playing get initial => _tracking.initial;

  /// A take at tempo starts over after a pause. The rest carries on from [game].
  Playing resumed(Playing game) => _session.request.atTempo ? initial : game.copy(tok: const {});

  List<GameEvent> start() {
    _since = _clock.now;
    return _session.start();
  }

  List<GameEvent> resume() {
    _since = _clock.now;
    return _session.resume();
  }

  List<GameEvent> pause() => _session.pause();
  List<GameEvent> advance() => _session.advance();
  bool changeSpeed(Speed speed) => _session.changeSpeed(speed);

  /// The key that started the session is not part of it.
  List<GameEvent> receive(Gesture gesture) => switch (gesture) {
    NotePlayed(:final time, :final pitch, :final force, pressed: true) when time > _since =>
      _session.play(pitch, force),
    _ => const [],
  };

  void sound(List<GameEvent> events, {required bool metronome}) =>
      _playNotes(events, metronome: metronome, velocities: velocities);

  Playing follow(Playing game, List<GameEvent> events) =>
      _tracking.follow(game, events, _clock.now);

  /// Clears the stripes of a wrong note when its time is over.
  Playing soothe(Playing game) => _tracking.soothe(game, _clock.now);
}
