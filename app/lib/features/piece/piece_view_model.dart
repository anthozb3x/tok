import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_application/tok_application.dart';
import 'package:tok_design/translation.dart';
import 'package:tok_domain/tok_domain.dart';

import '../navigation/navigation_view_model.dart';
import '../settings/settings_view_model.dart';
import '../services.dart';
import 'piece_state.dart';
import 'game_run.dart';

final pieceProvider = NotifierProvider<PieceViewModel, PieceState>(PieceViewModel.new);

/// The open piece: the book, the game, the pause and the summary.
class PieceViewModel extends Notifier<PieceState> {
  GameRun? _run;
  GameOrder? _order;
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
    _run = null;
    state = loaded.copy(hands: hands ?? loaded.hands.next);
  }

  void changeSpeed([Speed? speed]) {
    final loaded = _loaded;
    if (loaded == null) return;
    final newVersion = speed ?? loaded.speed.next;
    if (loaded.phase is Playing && !(_run?.changeSpeed(newVersion) ?? true)) return;
    if (loaded.phase is Paused) _run?.changeSpeed(newVersion);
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

  /// From the open passage to the end of the piece.
  void listenStraight() => _launch(Mode.listen, straight: true);

  /// After listening, we work on what we hear. At the end of the piece, on where it left from.
  void yourTurn() {
    if (_loaded?.phase case Playing(finished: true, :final from?)) {
      state = _loaded!.copy(number: from);
    }
    learn();
  }

  void learn({int? measure}) => _launch(Mode.learn, measure: measure);
  void take() => _launch(Mode.take);

  /// Plays the whole piece, with the force of the engraved takes.
  void replayTakes() {
    final loaded = _loaded;
    if (loaded == null) return;
    state = loaded.copy(number: 1);
    _launch(Mode.listen, straight: true, asEngraved: true);
  }

  void _launch(Mode mode, {int? measure, bool straight = false, bool asEngraved = false}) {
    _leavePlay();
    final loaded = _loaded;
    if (loaded == null) return;
    final from = straight ? loaded.number : null;
    _order = (mode: mode, measure: measure, from: from, asEngraved: asEngraved);
    final Session session;
    try {
      session = ref.read(prepareSessionProvider)(
        loaded.piece,
        passage: loaded.passage,
        mode: mode,
        hands: loaded.hands,
        speed: loaded.speed,
        settings: ref.read(settingsProvider),
        measure: measure,
        engravable: loaded.doubt == null,
        straight: straight,
      );
    } on SessionImpossible catch (e) {
      state = loaded.copy(phase: const AtBook(), message: tr(e.message));
      return;
    }
    final run = _run = GameRun(
      session,
      loaded.piece,
      ref.read(clockProvider),
      ref.read(playNotesProvider),
      velocities: asEngraved ? loaded.desk.disc.allForces(loaded.piece) : const {},
    );
    state = loaded.copy(phase: run.initial);
    _handle(run.start());
  }

  /// Where the music is, in quarter notes. Read by the view on every frame.
  double get position => _run?.position ?? 0;

  /// Called by the view on every frame.
  void advance() {
    final run = _run;
    if (run == null || _loaded?.phase is! Playing) return;
    _handle(run.advance());
    if (_loaded?.phase case final Playing game) {
      final calm = run.soothe(game);
      if (!identical(calm, game)) state = _loaded!.copy(phase: calm);
    }
  }

  void _receive(Gesture gesture) {
    if (_loaded?.phase is Playing) _handle(_run!.receive(gesture));
  }

  void _handle(List<GameEvent> events) {
    final loaded = _loaded;
    final run = _run;
    if (events.isEmpty || loaded == null || run == null) return;
    _counter.sign();
    run.sound(events, metronome: ref.read(settingsProvider).metronome);
    if (loaded.phase case final Playing game) {
      state = loaded.copy(
        // Straight through, the page turns with the music.
        number: run.straight ? loaded.piece.passageAt(run.position).number : null,
        phase: run.follow(game, events),
      );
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
      state = loaded.copy(
        phase: AtSummary(mode: _run!.mode, result: result),
      );
    }
  }

  void _engrave(Take take) {
    _storeTime();
    final loaded = _loaded!;
    final complete = loaded.desk.disc.complete;
    final engraving = ref.read(engraveTakeProvider)(loaded.desk, take);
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
      _handle(_run!.pause());
      _storeTime();
      state = loaded.copy(
        phase: Paused(game: game, measure: measure, unplugged: unplugged),
      );
    }
  }

  void resume() {
    final loaded = _loaded;
    if (loaded?.phase case final Paused pause) {
      final run = _run;
      // A hand or mode changed while paused: start over from the beginning.
      if (run == null) return restart();
      state = loaded!.copy(phase: run.resumed(pause.game));
      _handle(run.resume());
    }
  }

  void restart() {
    final loaded = _loaded;
    if (loaded == null || loaded.phase.mode == null) return;
    final (:mode, :measure, :from, :asEngraved) = _order!;
    state = loaded.copy(number: from);
    _launch(mode, measure: measure, straight: from != null, asEngraved: asEngraved);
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
    final run = _run;
    if (run != null) run.sound(run.pause(), metronome: false);
    _run = null;
    _storeTime();
  }

  void _storeTime() => unawaited(ref.read(countPlayTimeProvider)(_counter.stop()));
}
