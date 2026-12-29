import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/translation.dart';
import 'package:tok_domain/tok_domain.dart';

import '../piece/piece_view_model.dart';
import '../navigation/navigation_view_model.dart';
import '../settings/settings_view_model.dart';
import '../services.dart';
import 'review_state.dart';

export 'review_state.dart';

final reviewProvider = NotifierProvider<ReviewViewModel, ReviewState>(ReviewViewModel.new);

/// Reviews the doubtful measures of a piece, one by one.
class ReviewViewModel extends Notifier<ReviewState> {
  Session? _listening;
  Duration _since = Duration.zero;
  int _rank = 1;
  int _total = 1;

  @override
  ReviewState build() {
    final subscription = ref.read(noteSourceProvider).gestures.listen(_receive);
    ref.onDispose(subscription.cancel);
    return const ClosedReview();
  }

  Verification? get _verification => switch (state) {
    final Verification v => v,
    _ => null,
  };
  PieceRepository get _repository => ref.read(pieceRepositoryProvider);

  /// Starts with the doubt of [measure], if there is one.
  Future<void> open(PieceId id, {int? measure}) async {
    final open = await _repository.open(id);
    if (open == null) return;
    _rank = 1;
    _total = open.checkup.toVerify.length;
    _show(open, measure: measure);
    ref.read(navigationProvider.notifier).go(const ReviewLocation());
  }

  void _show(OpenedPiece open, {int? measure, String? message}) {
    final remaining = open.checkup.toVerify;
    if (remaining.isEmpty) {
      state = FinishedReview(open);
      return;
    }
    state = Verification(
      open: open,
      doubt: remaining.firstWhere((d) => d.measure == measure, orElse: () => remaining.first),
      rank: _rank.clamp(1, _total),
      total: _total,
      message: message,
    );
  }

  /// "It's fine as it is."
  Future<void> confirm() async {
    final v = _verification;
    if (v == null) return;
    _silence();
    final checkup = v.open.checkup.confirm(v.doubt);
    await _repository.keepCheckup(v.open.id, checkup);
    _rank++;
    _show(v.open.withCheckup(checkup));
  }

  Future<void> quit() async {
    _silence();
    final open = switch (state) {
      Verification(:final open) ||
      PhotoTracking(:final open) ||
      FinishedReview(:final open) => open,
      ClosedReview() => null,
    };
    state = const ClosedReview();
    if (open == null) return;
    // The book reads the piece again: its notes may have changed.
    await ref.read(pieceProvider.notifier).open(open.id);
    ref.read(navigationProvider.notifier).go(const PieceLocation());
  }

  // Listening.

  void listen() {
    final v = _verification;
    if (v == null) return;
    _silence();
    _play(v.open.piece, v.passage, measure: v.doubt.measure);
  }

  /// The whole piece, along with the photo.
  void followPhoto() {
    if (state case FinishedReview(:final open)) {
      state = PhotoTracking(open, measure: 1);
      _play(open.piece, open.piece.passages.first);
    }
  }

  /// "This note is wrong", along with the photo: the measure becomes a doubt.
  Future<void> report() async {
    if (state case PhotoTracking(:final open, :final measure)) {
      _silence();
      final checkup = open.checkup.report(measure, Hand.right);
      await _repository.keepCheckup(open.id, checkup);
      _rank = _total = 1;
      _show(open.withCheckup(checkup), measure: measure);
    }
  }

  void stop() {
    if (state case PhotoTracking(:final open)) {
      _silence();
      state = FinishedReview(open);
    }
  }

  void _play(Piece piece, Passage passage, {int? measure}) {
    _listening = ref.read(prepareSessionProvider)(
      piece,
      passage: passage,
      mode: Mode.listen,
      hands: PlayedHands.both,
      speed: Speed.initial,
      settings: ref.read(settingsProvider),
      measure: measure,
    );
    _hear(_listening!.start());
  }

  bool get listening => _listening != null;

  /// Called by the view on every frame while listening.
  void advance() => _hear(_listening?.advance() ?? const []);

  void _hear(List<GameEvent> events) {
    if (events.isEmpty) return;
    ref.read(playNotesProvider)(events, metronome: false);
    final position = _listening?.position ?? 0;
    final passage = _listening?.request.passage;
    if (events.any((e) => e is SessionFinished)) _listening = null;
    switch (state) {
      case final Verification v:
        state = v.copy(tok: _keys(v.tok, events), message: v.message);
      case PhotoTracking(:final open, :final tok) when passage != null:
        state = PhotoTracking(
          open,
          measure: passage.measureAt(position).number,
          tok: _keys(tok, events),
        );
        if (_listening == null) _chain(open, passage);
      case _:
    }
  }

  void _chain(OpenedPiece open, Passage finished) {
    final next = open.piece.passages.elementAtOrNull(finished.number);
    if (next == null) {
      state = FinishedReview(open);
    } else {
      _play(open.piece, next);
    }
  }

  static Set<Pitch> _keys(Set<Pitch> before, List<GameEvent> events) {
    final tok = {...before};
    for (final e in events) {
      if (e is TokPlayed) tok.add(e.note.pitch);
      if (e is TokReleased) tok.remove(e.note.pitch);
    }
    return tok;
  }

  void _silence() {
    final listening = _listening;
    _listening = null;
    _hear(listening?.pause() ?? const []);
  }

  // The correction.

  void correct() {
    final v = _verification;
    if (v == null) return;
    _silence();
    _since = ref.read(clockProvider).now;
    state = v.copy(
      draft: () =>
          Draft.de(v.open.piece, measure: v.doubt.measure, hand: v.doubt.hand, note: v.doubt.note),
    );
  }

  void _receive(Gesture gesture) {
    if (gesture is NotePlayed && gesture.pressed && gesture.time > _since) {
      edit((b) => b.changePitch(gesture.pitch));
    }
  }

  void edit(Draft Function(Draft) gesture) {
    final v = _verification;
    if (v case Verification(:final draft?, busy: false)) {
      state = v.copy(draft: () => gesture(draft));
    }
  }

  void choose(int rank) => edit((b) => b.choose(rank));
  void changeDuration(Beat duration) => edit((b) => b.changeDuration(duration));

  /// Goes back one edit, then leaves the correction when none is left.
  void cancel() {
    final v = _verification;
    if (v == null || v.busy) return;
    state = v.copy(draft: () => v.draft?.previous);
  }

  Future<void> confirmMeasure() async {
    final v = _verification;
    final draft = v?.draft;
    if (v == null || draft == null || v.busy) return;
    if (!draft.change) {
      state = v.copy(draft: () => null);
      return;
    }
    state = v.copy(busy: true);
    final failure = await ref.read(correctMeasureProvider)(v.open, draft);
    if (failure != null) {
      state = v.copy(
        busy: false,
        message: tr('I couldn’t write the correction. {0}', [tr(failure.message)]),
      );
      return;
    }
    await _reread(v.open.id, measure: v.doubt.measure);
  }

  Future<void> _reread(PieceId id, {int? measure}) async {
    final open = await _repository.open(id);
    if (open == null) return;
    final still = open.checkup.toVerify.any((d) => d.measure == measure);
    if (!still) _rank++;
    _show(
      open,
      measure: measure,
      message: still ? tr('It’s written, but the measure still doesn’t add up.') : null,
    );
  }

  /// Undoes the last written correction.
  Future<void> undoCorrection() async {
    if (state case FinishedReview(:final open)) {
      final failure = await ref.read(correctMeasureProvider).cancel(open);
      if (failure != null) {
        state = FinishedReview(open, message: tr('I couldn’t undo it. {0}', [tr(failure.message)]));
        return;
      }
      _rank = _total;
      await _reread(open.id);
    }
  }
}
