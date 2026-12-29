import '../sheet/piece.dart';
import '../sheet/values.dart';
import 'events.dart';
import 'timeline.dart';
import 'play_values.dart';

/// Dit si ce que joue l'utilisateur est juste.
abstract interface class Judge {
  List<GameEvent> play(Pitch pitch, Force force, Duration now);

  /// Ce que le temps qui passe décide.
  List<GameEvent> advance(Duration now);
  bool get finished;
  Result get result;
  List<Force> get velocities;
}

/// Apprendre : le morceau attend la bonne note.
class LearnJudge implements Judge {
  LearnJudge(List<Note> notes, {this.asTake = false})
    : steps = NoteStep.group(notes),
      _graceNotes = [
        for (final n in notes)
          if (n.grace) n,
      ];

  /// Rejouer le pas d'avant juste après l'avoir réussi n'est pas une erreur.
  static const tolerance = Duration(milliseconds: 120);

  /// Une prise qui attend : une note n'est juste que si on la trouve sans se tromper.
  final bool asTake;

  final List<NoteStep> steps;
  final List<Note> _graceNotes;
  final _played = <NoteId, Force>{};
  final _searched = <NoteId>{};
  int _rank = 0;
  int _mistakes = 0;
  Duration? _lastStep;

  int get rank => _rank;
  NoteStep? get expected => finished ? null : steps[_rank];

  @override
  bool get finished => _rank >= steps.length;

  @override
  List<GameEvent> advance(Duration now) => const [];

  @override
  List<GameEvent> play(Pitch pitch, Force force, Duration now) {
    final expected = this.expected;
    if (expected == null) return const [];
    final note = expected.notes.where((n) => n.pitch == pitch).firstOrNull;
    if (note == null) return _offStep(pitch, expected, now);
    if (_played.containsKey(note.id)) return const [];
    _played[note.id] = force;
    if (!expected.notes.every((n) => _played.containsKey(n.id))) return [NoteCorrect(note)];
    _rank++;
    _lastStep = now;
    return [NoteCorrect(note), StepDone(expected)];
  }

  List<GameEvent> _offStep(Pitch pitch, NoteStep expected, Duration now) {
    if (_replayed(pitch, now) || _graceNote(pitch)) return const [];
    _mistakes++;
    final remaining = [
      for (final n in expected.notes)
        if (!_played.containsKey(n.id)) n,
    ];
    _searched.addAll(remaining.map((n) => n.id));
    return [
      NoteWrong(pitch, [for (final n in remaining) n.pitch]),
    ];
  }

  bool _replayed(Pitch pitch, Duration now) {
    final since = _lastStep;
    return since != null &&
        now - since < tolerance &&
        steps[_rank - 1].notes.any((n) => n.pitch == pitch);
  }

  /// Entre le pas d'avant et le pas d'après, une petite note est à sa place.
  bool _graceNote(Pitch pitch) {
    final before = _rank == 0 ? Beat.zero : steps[_rank - 1].start;
    final after = _rank + 1 < steps.length ? steps[_rank + 1].start : null;
    return _graceNotes.any(
      (n) => n.pitch == pitch && n.start >= before && (after == null || n.start <= after),
    );
  }

  List<Note> get _notes => [for (final p in steps) ...p.notes];

  @override
  Result get result {
    final notes = _notes;
    if (asTake) {
      final missed = notes.where((n) => _searched.contains(n.id)).toList();
      return Result(
        score: Score.take(correct: notes.length - missed.length, mistakes: 0, notes: notes.length),
        notes: notes,
        missed: missed,
        mistakes: 0,
      );
    }
    return Result(
      score: Score.learn(notes: notes.length, mistakes: _mistakes),
      notes: notes,
      missed: const [],
      mistakes: _mistakes,
    );
  }

  @override
  List<Force> get velocities => [
    for (final n in _notes)
      asTake && _searched.contains(n.id) ? Force(0) : _played[n.id] ?? Force(0),
  ];
}

/// Prise au tempo : chaque note se joue à son heure.
class TakeJudge implements Judge {
  TakeJudge(List<Note> notes, this._timeline)
    : _notes = [
        for (final n in notes)
          if (!n.grace) n,
      ],
      _graceNotes = [
        for (final n in notes)
          if (n.grace) n,
      ];

  /// De part et d'autre de l'heure exacte, quel que soit le tempo.
  static const window = Duration(milliseconds: 240);

  final Timeline _timeline;
  final List<Note> _notes;
  final List<Note> _graceNotes;
  final _correct = <NoteId, Force>{};
  final _missed = <NoteId>{};
  int _mistakes = 0;

  Duration _gap(Note n, Duration now) => (now - _timeline.timeOf(n.start.value)).abs();

  bool _open(Note n) => !_correct.containsKey(n.id) && !_missed.contains(n.id);

  @override
  List<GameEvent> play(Pitch pitch, Force force, Duration now) {
    // Avant le départ, on peut se chauffer les doigts.
    if (now + window < _timeline.timeOf(_notes.first.start.value)) return const [];
    Note? near;
    for (final n in _notes) {
      if (n.pitch != pitch || !_open(n) || _gap(n, now) >= window) continue;
      if (near == null || _gap(n, now) < _gap(near, now)) near = n;
    }
    if (near != null) {
      _correct[near.id] = force;
      return [NoteCorrect(near)];
    }
    if (_graceNotes.any((n) => n.pitch == pitch && _gap(n, now) < window)) {
      return const [];
    }
    _mistakes++;
    return [
      NoteWrong(pitch, [
        for (final n in _notes)
          if (_open(n) && _gap(n, now) < window) n.pitch,
      ]),
    ];
  }

  @override
  List<GameEvent> advance(Duration now) => [
    for (final n in _notes)
      if (_open(n) && now >= _timeline.timeOf(n.start.value) + window) _miss(n),
  ];

  NoteMissed _miss(Note n) {
    _missed.add(n.id);
    return NoteMissed(n);
  }

  @override
  bool get finished => !_notes.any(_open);

  @override
  Result get result => Result(
    score: Score.take(correct: _correct.length, mistakes: _mistakes, notes: _notes.length),
    notes: _notes,
    missed: [
      for (final n in _notes)
        if (!_correct.containsKey(n.id)) n,
    ],
    mistakes: _mistakes,
  );

  @override
  List<Force> get velocities => [for (final n in _notes) _correct[n.id] ?? Force(0)];
}
