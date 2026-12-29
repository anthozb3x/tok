import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_domain/tok_domain.dart';

import '../piece/piece_view_model.dart';
import '../navigation/navigation_view_model.dart';
import '../settings/settings_view_model.dart';
import '../services.dart';
import 'review_state.dart';

export 'review_state.dart';

final reviewProvider = NotifierProvider<ReviewViewModel, ReviewState>(ReviewViewModel.new);

/// Passe en revue les mesures douteuses d'un morceau, une par une.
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

  /// Commence par le doute de [mesure], s'il y en a un.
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

  /// « C'est bon comme ça. »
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
    // Le livre relit le morceau : ses notes ont pu changer.
    await ref.read(pieceProvider.notifier).open(open.id);
    ref.read(navigationProvider.notifier).go(const PieceLocation());
  }

  // L'écoute.

  void listen() {
    final v = _verification;
    if (v == null) return;
    _silence();
    _play(v.open.piece, v.passage, measure: v.doubt.measure);
  }

  /// Tout le morceau, en suivant la photo.
  void followPhoto() {
    if (state case FinishedReview(:final open)) {
      state = PhotoTracking(open, measure: 1);
      _play(open.piece, open.piece.passages.first);
    }
  }

  /// « Cette note est fausse », en suivant la photo : la mesure devient un doute.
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

  /// Appelé par la Vue à chaque image pendant l'écoute.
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

  // La correction.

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

  /// Revient d'un geste, puis quitte la correction quand il n'y en a plus.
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
        message: 'Je n’ai pas pu écrire la correction. ${failure.message}',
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
      message: still ? 'C’est écrit, mais la mesure ne tombe toujours pas juste.' : null,
    );
  }

  /// Annule la dernière correction écrite.
  Future<void> undoCorrection() async {
    if (state case FinishedReview(:final open)) {
      final failure = await ref.read(correctMeasureProvider).cancel(open);
      if (failure != null) {
        state = FinishedReview(open, message: 'Je n’ai pas pu annuler. ${failure.message}');
        return;
      }
      _rank = _total;
      await _reread(open.id);
    }
  }
}
