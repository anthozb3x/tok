import '../sheet/piece.dart';
import '../sheet/values.dart';
import 'events.dart';
import 'judges.dart';
import 'timeline.dart';
import 'play_values.dart';

enum SessionState { ready, running, paused, finished }

/// Ce qu'on demande à une séance.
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
  });

  final Passage passage;
  final Mode mode;
  final PlayedHands hands;
  final Speed speed;

  /// Pour ne travailler qu'une mesure du passage.
  final int? measure;

  /// Une mesure pour rien avant de partir.
  final bool countIn;

  /// Le morceau attend la bonne note. Sinon, il avance au tempo.
  final bool wait;

  /// Faux si une mesure du passage est à vérifier : la prise se joue, mais ne se grave pas.
  final bool engravable;

  bool get atTempo => mode != Mode.listen && !wait;
}

/// Pourquoi une séance ne peut pas démarrer.
class SessionImpossible implements Exception {
  const SessionImpossible(this.hands);
  final PlayedHands hands;

  String get message => switch (hands) {
    PlayedHands.right => 'La main droite ne joue pas ici.',
    PlayedHands.left => 'La main gauche ne joue pas ici.',
    PlayedHands.both => 'Il n’y a rien à jouer ici.',
  };
}

/// Une partie jouée sur un passage. Elle reçoit l'heure et les notes, et répond par des
/// événements : la même partie donne toujours le même résultat.
class Session {
  /// Lève [SeanceImpossible] si la main choisie n'a rien à jouer.
  Session(Piece piece, this.request, this._clock)
    : _pieceTempo = piece.tempo,
      _speed = request.speed,
      _measures = [
        for (final m in request.passage.measures)
          if (request.measure == null || m.number == request.measure) m,
      ] {
    if (_measures.isEmpty) throw ArgumentError.value(request.measure, 'mesure');
    _notes = [
      for (final n in piece.notesOf(request.passage))
        if (request.measure == null || n.measure == request.measure) n,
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

  /// Ce que Tok fera, dans l'ordre du temps.
  final _agenda = <(double, GameEvent)>[];
  final _sounding = <Note>{};
  double _limit = double.infinity;
  double _haltScreen = 0;

  SessionState get state => _state;
  Speed get speed => _speed;
  double get _start => _measures.first.start.value;
  double get _end => _measures.last.end.value;

  List<Note> get _mine => [
    for (final n in _notes)
      if (request.hands.includes(n.hand)) n,
  ];

  /// Où on en est, en noires. Négatif pendant un décompte en tête de morceau.
  /// En mode apprendre, elle s'arrête au pas attendu.
  double get position {
    if (_state == SessionState.ready) return _start;
    if (_state != SessionState.running) return _haltScreen;
    final p = _timeline.position(_clock.now);
    return p > _limit ? _limit : p;
  }

  /// Le pas à jouer, en mode apprendre.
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
    final tempo = _speed.de(_pieceTempo);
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

  /// Tok joue l'autre main de [depuis] jusqu'au pas suivant, puis attend.
  void _wait(LearnJudge judge, double since) {
    _timeline = Timeline(initial: since, time: _clock.now, tempo: _speed.de(_pieceTempo));
    _limit = judge.expected?.start.value ?? _end;
    _agenda.removeWhere((a) => a.$2 is TokPlayed || a.$2 is MetronomeBeat);
    _schedule(_otherHand, since, _limit);
  }

  void _schedule(Iterable<Note> notes, double de, double a) {
    for (final n in notes) {
      final start = n.start.value;
      if (start < de - NoteStep.gap || start >= a - NoteStep.gap) continue;
      _agenda
        ..add((start, TokPlayed(n)))
        ..add((start + n.resonance.value, TokReleased(n)));
    }
    for (final m in _measures) {
      for (var t = 0; t * m.oneBeat.value < m.duration.value - Beat.noGap; t++) {
        final when = m.start.value + t * m.oneBeat.value;
        if (when >= de && when < a) _agenda.add((when, MetronomeBeat(first: t == 0)));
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

  /// À la même heure, on relâche avant de rejouer, et le grave passe devant.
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

  /// À appeler souvent : rend tout ce qui est arrivé depuis la dernière fois.
  List<GameEvent> advance() {
    if (_state != SessionState.running) return const [];
    final now = _clock.now;
    // Les fins de note dépassent la limite : elles suivent l'heure, pas l'attente.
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
    _haltScreen = _end;
    _state = SessionState.finished;
    final result = _judge?.result;
    final low =
        request.mode == Mode.take &&
        request.measure == null &&
        request.engravable &&
        (result?.score.low ?? false);
    return [
      ..._silence(),
      SessionFinished(result),
      if (low)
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
    _haltScreen = position;
    _state = SessionState.paused;
    return _silence();
  }

  /// Une prise repart du début, après un décompte. Le reste continue où il en était.
  List<GameEvent> resume() => _state == SessionState.paused ? _leave(_haltScreen) : const [];

  /// Refusé pendant une prise au tempo : elle se joue d'une traite.
  bool changeSpeed(Speed speed) {
    if (request.atTempo && _state == SessionState.running) return false;
    _speed = speed;
    if (_state == SessionState.running) {
      _timeline = _timeline.atTempo(speed.de(_pieceTempo), _clock.now);
    }
    return true;
  }
}
