import 'package:tok_domain/tok_domain.dart';

import 'piece_state.dart';

/// Turns the engine's events into what the playing screen shows.
class PlayTracking {
  PlayTracking(Piece piece, this._request)
    : _step = NoteStep.group(
        piece
            .notesOf(_request.passage)
            .where(
              (n) =>
                  _request.hands.includes(n.hand) &&
                  (_request.measure == null || n.measure == _request.measure),
            ),
      );

  /// How long a wrong note stays striped.
  static const stripe = Duration(milliseconds: 900);

  final SessionRequest _request;
  final List<NoteStep> _step;
  Duration _stripeEnd = Duration.zero;

  bool get _listening => _request.mode == Mode.listen;

  Playing get initial => Playing(
    mode: _request.mode,
    current: _listening ? const [] : _step.firstOrNull?.notes ?? const [],
    from: _request.straight ? _request.passage.number : null,
  );

  Playing follow(Playing game, List<GameEvent> events, Duration now) {
    final played = {...game.played};
    final missed = {...game.missed};
    final tok = {...game.tok};
    var wrong = game.wrong;
    var index = game.index;
    var countIn = game.countIn;
    var current = game.current;
    for (final e in events) {
      switch (e) {
        case TokPlayed(:final note):
          tok.add(note.pitch);
          if (_listening) current = _add(current, note, played);
        case TokReleased(:final note):
          tok.remove(note.pitch);
          if (_listening) played.add(note.id);
        case MetronomeBeat():
          countIn = e.countIn;
        case NoteCorrect(:final note):
          played.add(note.id);
          wrong = const {};
          index = null;
        case NoteMissed(:final note):
          missed.add(note.id);
        case NoteWrong():
          wrong = {e.pitch};
          index = e.expected;
          _stripeEnd = now + stripe;
        case StepDone() || SessionFinished() || PassageEngraved():
      }
    }
    return Playing(
      mode: game.mode,
      played: played,
      missed: missed,
      current: _listening ? current : _toPlay(played, missed),
      wrong: wrong,
      tok: tok,
      index: index,
      countIn: countIn,
      finished: events.any((e) => e is SessionFinished),
      from: game.from,
    );
  }

  /// While listening, the highlight follows the chosen hand. A chord moves as one block.
  List<Note> _add(List<Note> current, Note note, Set<NoteId> played) {
    if (!_request.hands.includes(note.hand) || note.grace) return current;
    final set = current.isNotEmpty && note.start.value - current.first.start.value < NoteStep.gap;
    if (set) return [...current, note];
    played.addAll(current.map((n) => n.id));
    return [note];
  }

  List<Note> _toPlay(Set<NoteId> played, Set<NoteId> missed) {
    for (final steps in _step) {
      final remaining = [
        for (final n in steps.notes)
          if (!played.contains(n.id) && !missed.contains(n.id)) n,
      ];
      if (remaining.isNotEmpty) return remaining;
    }
    return const [];
  }

  /// Clears the stripes of a wrong note when its time is over.
  Playing soothe(Playing game, Duration now) =>
      game.wrong.isEmpty || now < _stripeEnd ? game : game.copy(wrong: const {}, index: () => null);
}
