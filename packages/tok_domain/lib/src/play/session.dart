import '../sheet/piece.dart';
import '../sheet/values.dart';
import 'events.dart';
import 'judges.dart';
import 'timeline.dart';
import 'play_values.dart';

enum SessionState { ready, running, paused, finished }

/// What is asked of a session.
class SessionRequest {
  const SessionRequest({
    required this.passage,
    required this.mode,
    this.hands = PlayedHands.right,
    this.speed = Speed.initial,
    this.measure,
    this.countIn = true,
    this.wait = true,
    this.engravable = true,
    this.straight = false,
  }) : assert(!straight || mode == Mode.listen, 'only listening goes straight through');

  final Passage passage;
  final Mode mode;
  final PlayedHands hands;
  final Speed speed;

  /// To work on a single measure of the passage.
  final int? measure;

  /// An empty measure before starting.
  final bool countIn;

  /// The piece waits for the right note. Otherwise, it moves at tempo.
  final bool wait;

  /// False if a measure of the passage needs checking: the take can be played, but not
  /// engraved.
  final bool engravable;

  /// Straight through: from [passage] to the end of the piece, without a stop.
  final bool straight;

  bool _includes(int measure) => straight
      ? measure >= passage.first
      : measure >= passage.first && measure <= passage.last && measure == (this.measure ?? measure);

  bool get atTempo => mode != Mode.listen && !wait;
}

/// Why a session cannot start.
class SessionImpossible implements Exception {
  const SessionImpossible(this.hands);
  final PlayedHands hands;

  String get message => switch (hands) {
    PlayedHands.right => 'The right hand does not play here.',
    PlayedHands.left => 'The left hand does not play here.',
    PlayedHands.both => 'There is nothing to play here.',
  };
}

/// A run played on a passage. It receives the time and the notes, and answers with events: the
/// same run always gives the same result.
class Session {
  /// Throws [SessionImpossible] if the chosen hand has nothing to play.
  Session(Piece piece, this.request, this._clock)
    : _pieceTempo = piece.tempo,
      _speed = request.speed,
      _measures = [
        for (final m in piece.measures)
          if (request._includes(m.number)) m,
      ] {
    if (_measures.isEmpty) throw ArgumentError.value(request.measure, 'measure');
    _notes = [
      for (final n in piece.notes)
        if (request._includes(n.measure)) n,
    ];
    final toPlay = _notes.where((n) => !n.grace && request.hands.includes(n.hand));
    if (request.mode != Mode.listen && toPlay.isEmpty) throw SessionImpossible(request.hands);
  }

  final SessionRequest request;
  final Clock _clock;
  final Tempo _pieceTempo;
  final List<Measure> _measures;
  late final List<Note> _notes;

  SessionState _state = SessionState.ready;
  Speed _speed;
  late Timeline _timeline;
  Judge? _judge;

  /// What Tok will do, in time order.
  final _agenda = <(double, GameEvent)>[];
  final _sounding = <Note>{};
  double _limit = double.infinity;
  double _stoppedAt = 0;

  SessionState get state => _state;
  Speed get speed => _speed;
  double get _start => _measures.first.start.value;
  double get _end => _measures.last.end.value;

  List<Note> get _mine => [
    for (final n in _notes)
      if (request.hands.includes(n.hand)) n,
  ];

  /// Where we are, in quarter notes. Negative during a count-in at the head of a piece. In
  /// learning mode, it stops at the expected step.
  double get position {
    if (_state == SessionState.ready) return _start;
    if (_state != SessionState.running) return _stoppedAt;
    final p = _timeline.position(_clock.now);
    return p > _limit ? _limit : p;
  }

  /// The step to play, in learning mode.
  NoteStep? get expected => switch (_judge) {
    final LearnJudge j => j.expected,
    _ => null,
  };

  List<GameEvent> start() {
    if (_state != SessionState.ready) return const [];
    return _leave(_start);
  }

  List<GameEvent> _leave(double since) {
    _state = SessionState.running;
    _agenda.clear();
    _limit = double.infinity;
    final tempo = _speed.of(_pieceTempo);
    final now = _clock.now;
    if (request.mode == Mode.listen) {
      _timeline = Timeline(initial: since, time: now, tempo: tempo);
      _schedule(_notes, since, _end);
    } else if (request.atTempo) {
      final before = request.countIn ? _measures.first.expectedDuration.value : 0;
      _timeline = Timeline(initial: _start - before, time: now, tempo: tempo);
      _judge = TakeJudge(_mine, _timeline);
      if (request.countIn) _countDown();
      _schedule(_otherHand, _start, _end);
    } else {
      final judge = _judge ??= LearnJudge(_mine, asTake: request.mode == Mode.take);
      _wait(judge as LearnJudge, since);
    }
    return advance();
  }

  Iterable<Note> get _otherHand => _notes.where((n) => !request.hands.includes(n.hand));

  /// Tok plays the other hand from [since] to the next step, then waits.
  void _wait(LearnJudge judge, double since) {
    _timeline = Timeline(initial: since, time: _clock.now, tempo: _speed.of(_pieceTempo));
    _limit = judge.expected?.start.value ?? _end;
    _agenda.removeWhere((a) => a.$2 is TokPlayed || a.$2 is MetronomeBeat);
    _schedule(_otherHand, since, _limit);
  }

  void _schedule(Iterable<Note> notes, double from, double to) {
    for (final n in notes) {
      final start = n.start.value;
      if (start < from - NoteStep.gap || start >= to - NoteStep.gap) continue;
      _agenda
        ..add((start, TokPlayed(n)))
        ..add((start + n.resonance.value, TokReleased(n)));
    }
    for (final m in _measures) {
      for (var t = 0; t * m.oneBeat.value < m.duration.value - Beat.noGap; t++) {
        final when = m.start.value + t * m.oneBeat.value;
        if (when >= from && when < to) _agenda.add((when, MetronomeBeat(first: t == 0)));
      }
    }
    _tidy();
  }

  void _countDown() {
    final m = _measures.first;
    for (var t = 0; t < m.beats; t++) {
      _agenda.add((
        _timeline.initial + t * m.oneBeat.value,
        MetronomeBeat(first: t == 0, countIn: t + 1),
      ));
    }
  }

  /// At the same time, release comes before replay, and low notes first.
  void _tidy() {
    int rank(GameEvent e) => switch (e) {
      TokReleased(:final note) => note.pitch.midi,
      MetronomeBeat() => 200,
      TokPlayed(:final note) => 300 + note.pitch.midi,
      _ => 500,
    };
    _agenda.sort((a, b) {
      final order = a.$1.compareTo(b.$1);
      return order != 0 ? order : rank(a.$2) - rank(b.$2);
    });
  }

  /// Call often: returns everything that happened since the last time.
  List<GameEvent> advance() {
    if (_state != SessionState.running) return const [];
    final now = _clock.now;
    // Note ends go past the limit: they follow the time, not the waiting.
    final here = _timeline.position(now) + 1e-6;
    final events = <GameEvent>[];
    while (_agenda.isNotEmpty && _agenda.first.$1 <= here) {
      final (_, e) = _agenda.removeAt(0);
      if (e is TokPlayed) _sounding.add(e.note);
      if (e is TokReleased && !_sounding.remove(e.note)) continue;
      events.add(e);
    }
    events.addAll(_judge?.advance(now) ?? const []);
    if (_isFinished(here)) events.addAll(_finish());
    return events;
  }

  bool _isFinished(double here) {
    if (_judge is LearnJudge) return _judge!.finished && _agenda.isEmpty;
    return here >= _end && (_judge?.finished ?? true);
  }

  List<GameEvent> _finish() {
    _stoppedAt = _end;
    _state = SessionState.finished;
    final result = _judge?.result;
    final engraved =
        request.mode == Mode.take &&
        request.measure == null &&
        request.engravable &&
        (result?.score.engraves ?? false);
    return [
      ..._silence(),
      SessionFinished(result),
      if (engraved)
        PassageEngraved(
          Take(
            passage: request.passage.number,
            score: result!.score,
            hands: request.hands,
            speed: _speed,
            velocities: _judge!.velocities,
          ),
        ),
    ];
  }

  List<GameEvent> _silence() {
    final ends = [for (final n in _sounding) TokReleased(n)];
    _sounding.clear();
    return ends;
  }

  List<GameEvent> play(Pitch pitch, [Force force = Force.average]) {
    final judge = _judge;
    if (_state != SessionState.running || judge == null) return const [];
    final before = advance();
    if (_state != SessionState.running) return before;
    final events = judge.play(pitch, force, _clock.now);
    if (judge is LearnJudge && events.lastOrNull is StepDone) {
      _wait(judge, (events.last as StepDone).steps.start.value);
    }
    return [...before, ...events, ...advance()];
  }

  List<GameEvent> pause() {
    if (_state != SessionState.running) return const [];
    _stoppedAt = position;
    _state = SessionState.paused;
    return _silence();
  }

  /// A take starts over, after a count-in. The rest carries on where it was.
  List<GameEvent> resume() => _state == SessionState.paused ? _leave(_stoppedAt) : const [];

  /// Refused during a take at tempo: it is played in one go.
  bool changeSpeed(Speed speed) {
    if (request.atTempo && _state == SessionState.running) return false;
    _speed = speed;
    if (_state == SessionState.running) {
      _timeline = _timeline.atTempo(speed.of(_pieceTempo), _clock.now);
    }
    return true;
  }
}
