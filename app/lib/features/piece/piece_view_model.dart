import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_application/tok_application.dart';
import 'package:tok_design/translation.dart';
import 'package:tok_domain/tok_domain.dart';

import '../navigation/navigation_view_model.dart';
import '../settings/settings_view_model.dart';
import '../services.dart';
import 'piece_state.dart';
import 'play_tracking.dart';

final pieceProvider = NotifierProvider<PieceViewModel, PieceState>(PieceViewModel.new);

/// The open piece: the book, the game, the pause and the summary.
class PieceViewModel extends Notifier<PieceState> {
  Session? _session;
  PlayTracking? _tracking;
  int? _measure;
  Duration _initial = Duration.zero;

  /// Replay every take, one after the other.
  bool _chain = false;
  late final _counter = PlayCounter(ref.read(clockProvider));

  @override
  PieceState build() {
    final gestures = ref.read(noteSourceProvider).gestures.listen(_receive);
    final hardware = ref.read(midiInputProvider).events.listen(_plugIn);
    ref.onDispose(gestures.cancel);
    ref.onDispose(hardware.cancel);
    // Changing tabs while playing pauses.
    ref.listen(navigationProvider, (_, location) {
      if (location is! PieceLocation) pause();
    });
    return const NoPiece();
  }

  LoadedPiece? get _loaded => switch (state) {
    final LoadedPiece p => p,
    _ => null,
  };

  Future<void> open(PieceId id, {int? passage}) async {
    _leavePlay();
    final desk = await ref.read(openPieceProvider)(id);
    if (desk == null) {
      state = const NoPiece(notFound: true);
      return;
    }
    state = LoadedPiece(
      desk: desk,
      number: passage ?? desk.disc.next,
      hands: PlayedHands.toBegin(desk.piece.hands),
      speed: ref.read(settingsProvider).startTempo,
    );
  }

  /// The piece is deleted: if it was open, put it away.
  void forget(PieceId id) {
    if (_loaded?.desk.open.id != id) return;
    _leavePlay();
    state = const NoPiece();
  }

  // The book.

  void nextPage() => _turn(1);
  void previousPage() => _turn(-1);

  void _turn(int direction) {
    final loaded = _loaded;
    if (loaded == null || loaded.phase is! AtBook) return;
    final number = loaded.number + direction;
    if (number < 1 || number > loaded.piece.passages.length) return;
    state = loaded.copy(number: number);
  }

  void changeHands([PlayedHands? hands]) {
    final loaded = _loaded;
    if (loaded == null || loaded.phase is Playing) return;
    // Another hand is another game: the paused session is lost.
    _session = null;
    state = loaded.copy(hands: hands ?? loaded.hands.next);
  }

  void changeSpeed([Speed? speed]) {
    final loaded = _loaded;
    if (loaded == null) return;
    final newVersion = speed ?? loaded.speed.next;
    if (loaded.phase is Playing && !(_session?.changeSpeed(newVersion) ?? true)) return;
    if (loaded.phase is Paused) _session?.changeSpeed(newVersion);
    state = loaded.copy(speed: newVersion);
  }

  void atBook() {
    _leavePlay();
    final loaded = _loaded;
    if (loaded != null) state = loaded.copy(phase: const AtBook());
  }

  /// After an engraved take, the next passage to work on.
  void nextPassage() {
    final loaded = _loaded;
    if (loaded == null) return;
    final last = loaded.number == loaded.piece.passages.length;
    state = loaded.copy(
      phase: const AtBook(),
      number: last ? loaded.desk.disc.next : loaded.number + 1,
    );
  }

  // The game.

  void listen() => _launch(Mode.listen);
  void learn({int? measure}) => _launch(Mode.learn, measure: measure);
  void take() => _launch(Mode.take);

  /// Plays the whole piece, with the force of the engraved takes.
  void replayTakes() {
    final loaded = _loaded;
    if (loaded == null) return;
    state = loaded.copy(number: 1);
    _launch(Mode.listen, chain: true);
  }

  void _launch(Mode mode, {int? measure, bool chain = false}) {
    _leavePlay();
    final loaded = _loaded;
    if (loaded == null) return;
    try {
      _measure = measure;
      _chain = chain;
      _session = ref.read(prepareSessionProvider)(
        loaded.piece,
        passage: loaded.passage,
        mode: mode,
        hands: loaded.hands,
        speed: loaded.speed,
        settings: ref.read(settingsProvider),
        measure: measure,
        engravable: loaded.doubt == null,
      );
    } on SessionImpossible catch (e) {
      state = loaded.copy(phase: const AtBook(), message: tr(e.message));
      return;
    }
    final tracking = _tracking = PlayTracking(loaded.piece, _session!.request);
    _initial = ref.read(clockProvider).now;
    state = loaded.copy(phase: tracking.initial);
    _handle(_session!.start());
  }

  /// Where the music is, in quarter notes. Read by the view on every frame.
  double get position => _session?.position ?? 0;

  /// Called by the view on every frame.
  void advance() {
    final session = _session;
    final tracking = _tracking;
    if (session == null || tracking == null || _loaded?.phase is! Playing) return;
    _handle(session.advance());
    if (_loaded?.phase case final Playing game) {
      final calm = tracking.soothe(game, ref.read(clockProvider).now);
      if (!identical(calm, game)) state = _loaded!.copy(phase: calm);
    }
  }

  void _receive(Gesture gesture) {
    // The key that started the session is not part of it.
    if (gesture is! NotePlayed || !gesture.pressed || gesture.time <= _initial) return;
    if (_loaded?.phase is Playing) _handle(_session!.play(gesture.pitch, gesture.force));
  }

  void _handle(List<GameEvent> events) {
    final loaded = _loaded;
    if (events.isEmpty || loaded == null) return;
    _counter.sign();
    ref.read(playNotesProvider)(
      events,
      metronome: ref.read(settingsProvider).metronome,
      velocities: _chain ? loaded.desk.disc.forces(loaded.piece, loaded.number) : const {},
    );
    if (loaded.phase case final Playing game) {
      final now = ref.read(clockProvider).now;
      state = loaded.copy(phase: _tracking!.follow(game, events, now));
    }
    final end = events.whereType<SessionFinished>().firstOrNull;
    final engraved = events.whereType<PassageEngraved>().firstOrNull;
    // A measure reported during the take holds the passage back.
    if (engraved != null && loaded.doubt == null) {
      _engrave(engraved.take);
    } else if (end != null) {
      _finish(end.result);
    }
  }

  void _finish(Result? result) {
    _storeTime();
    final loaded = _loaded!;
    if (result != null) {
      final mode = _session!.request.mode;
      state = loaded.copy(
        phase: AtSummary(mode: mode, result: result),
      );
    } else if (_chain && loaded.number < loaded.piece.passages.length) {
      state = loaded.copy(number: loaded.number + 1);
      _launch(Mode.listen, chain: true);
    }
  }

  void _engrave(Take take) {
    _storeTime();
    final loaded = _loaded!;
    final complete = loaded.desk.disc.complete;
    // The screen does not wait for the disk: the computation is immediate, the write follows.
    final engraving = loaded.desk.disc.engrave(take, ref.read(calendarProvider).today);
    unawaited(ref.read(engraveTakeProvider)(loaded.desk, take));
    state = loaded.copy(
      desk: loaded.desk.withDisc(engraving.disc),
      phase: engraving.disc.complete && !complete
          ? const AllEngraved()
          : EngravedTake(take: take, best: engraving.best),
    );
  }

  /// "This note is wrong." The current measure needs checking.
  void report() {
    final loaded = _loaded;
    if (loaded?.phase is! Playing) return;
    final open = loaded!.desk.open;
    final measure = loaded.passage.measureAt(position).number;
    final hand = (loaded.phase as Playing).current.firstOrNull?.hand ?? Hand.right;
    final checkup = open.checkup.report(measure, hand);
    unawaited(ref.read(pieceRepositoryProvider).keepCheckup(open.id, checkup));
    state = loaded.copy(
      desk: Desk(open.withCheckup(checkup), loaded.desk.disc),
      message: tr('Noted, measure {0}. We’ll check it together.', [measure]),
    );
  }

  // The pause.

  void pause({bool unplugged = false}) {
    final loaded = _loaded;
    if (loaded?.phase case final Playing game when !game.finished) {
      final measure = loaded!.passage.measureAt(position).number;
      _handle(_session!.pause());
      _storeTime();
      state = loaded.copy(
        phase: Paused(game: game, measure: measure, unplugged: unplugged),
      );
    }
  }

  void resume() {
    final loaded = _loaded;
    if (loaded?.phase case final Paused pause) {
      final session = _session;
      // A hand or mode changed while paused: start over from the beginning.
      if (session == null) return _launch(pause.game.mode, measure: _measure);
      final tracking = _tracking!;
      _initial = ref.read(clockProvider).now;
      state = loaded!.copy(
        phase: session.request.atTempo ? tracking.initial : pause.game.copy(tok: const {}),
      );
      _handle(session.resume());
    }
  }

  void restart() {
    final mode = _loaded?.phase.mode;
    if (mode != null) _launch(mode, measure: _measure);
  }

  void _plugIn(HardwareEvent e) {
    switch (e) {
      case KeyboardUnplugged():
        pause(unplugged: true);
      case KeyboardPlugged():
        if (_loaded?.phase case final Paused p when p.unplugged) {
          state = _loaded!.copy(phase: p.pluggedBack);
        }
    }
  }

  void _leavePlay() {
    final session = _session;
    if (session != null) {
      ref.read(playNotesProvider)(session.pause(), metronome: false);
    }
    _session = null;
    _tracking = null;
    _storeTime();
  }

  void _storeTime() => unawaited(ref.read(countPlayTimeProvider)(_counter.stop()));
}
