import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart';

import '../texts.dart';
import 'book_view.dart';
import 'piece_state.dart';
import 'piece_view_model.dart';
import 'passage_sheet.dart';

/// Listening, learning and taking: the same view, only the state changes.
class GameView {
  GameView(
    this.loaded,
    this.game,
    this.vm, {
    required this.names,
    required this.spoken,
    required this.span,
  });

  final LoadedPiece loaded;
  final Playing game;
  final PieceViewModel vm;

  /// Written on the keys.
  final NoteNames names;

  /// Said in sentences.
  final NoteNames spoken;

  /// The keys of the real keyboard.
  final KeySpan span;

  /// The notes the user plays, or hears.
  late final _notes = [
    for (final n in loaded.piece.notesOf(loaded.passage))
      if (loaded.hands.includes(n.hand) && !n.grace) n,
  ];

  double get _tempo => loaded.speed.of(loaded.piece.tempo).perMinute;

  TokScreen screen({required double position}) =>
      game.mode == Mode.listen ? _listening() : _game(position);

  TokScreen _listening() => TokScreen(
    title: tr('Listening to passage {0}', [loaded.number]),
    header: pieceHeader(loaded, vm),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 28,
      children: [
        RibbonCard(loaded: loaded, game: game),
        ScreenTitle(
          tr('Listen first.'),
          phrase: tr('Passage {0}, {1}. I play, you watch the keys.', [
            loaded.number,
            tr(loaded.hands.text).toLowerCase(),
          ]),
        ),
      ],
    ),
    piano: WalkingPiano(
      pose: game.finished ? PianoPose.waiting : PianoPose.walking,
      tempo: _tempo,
      size: 300,
    ),
    labels: [
      KeyLabel(pianoKey: 47, text: tr('To the book'), action: vm.atBook),
      KeyLabel(pianoKey: 57, text: tr('Listen again'), action: vm.restart),
      KeyLabel(
        pianoKey: 71,
        text: tr('Your turn'),
        main: true,
        action: loaded.guided ? vm.take : vm.yourTurn,
      ),
    ],
    keyboard: PlayerKeyboard(
      states: {
        for (final n in game.current)
          if (game.tok.contains(n.pitch)) n.pitch.midi: PianoKeyState.toPlay,
      },
      pressed: _tok,
      names: _name(span.number <= 36 ? _notes.map((n) => n.pitch.midi) : const []),
    ),
    corner: [?_report],
    shortcuts: _shortcuts(vm.atBook),
  );

  TokScreen _game(double position) {
    final zoom = KeySpan.around(_notes.map((n) => n.pitch.midi), within: span);
    return TokScreen(
      title: tr('{0}, passage {1}', [
        game.mode == Mode.take ? tr('Take') : tr('Learn'),
        loaded.number,
      ]),
      header: pieceHeader(loaded, vm),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          RibbonCard(loaded: loaded, game: game),
          Semantics(liveRegion: true, child: TokText(_instruction, role: TextRole.loud)),
        ],
      ),
      corner: [
        TokButton(tr('To the book'), style: TokButtonStyle.full, action: vm.atBook),
        TokButton(tr('Pause'), style: TokButtonStyle.light, action: vm.pause),
        ?_report,
      ],
      lane: NotesLane(span: zoom, notes: _lane(position).toList()),
      piano: WalkingPiano(pose: _loaded, tempo: _tempo, size: 320),
      keyboard: PlayerKeyboard(
        zoom: zoom,
        states: {
          for (final n in game.current) n.pitch.midi: PianoKeyState.toPlay,
          for (final h in game.wrong) h.midi: PianoKeyState.wrong,
        },
        pressed: _tok,
        names: _name([for (var m = zoom.first; m <= zoom.last; m++) m]),
      ),
      shortcuts: _shortcuts(vm.pause),
    );
  }

  /// The sheet is sometimes more wrong than the player. A MIDI file cannot be corrected.
  Widget? get _report => loaded.desk.open.correctable && !game.finished
      ? TokButton(tr('This note is wrong'), action: vm.report)
      : null;

  /// A line under the sheet: the count-in, then what to look for.
  String get _instruction {
    final countIn = game.countIn;
    final index = game.index;
    if (countIn != null) return '$countIn';
    if (index == null) return loaded.message ?? '';
    if (index.isEmpty) return tr('Nothing to play here.');
    return tr('Look for {0}.', [enumerate(index.map((h) => h.name(spoken)).toSet())]);
  }

  PianoPose get _loaded => game.wrong.isNotEmpty
      ? PianoPose.failed
      : game.countIn != null
      ? PianoPose.waiting
      : game.mode == Mode.take
      ? PianoPose.running
      : PianoPose.walking;

  Set<int> get _tok => {for (final h in game.tok) h.midi};

  Map<ShortcutActivator, VoidCallback> _shortcuts(VoidCallback escape) => {
    const SingleActivator(LogicalKeyboardKey.escape): escape,
  };

  /// Black keys are only named if they are to be played: there is no room.
  Map<int, String> _name(Iterable<int> keys) {
    final useful = {for (final n in _notes) n.pitch.midi};
    return {
      if (names != NoteNames.none)
        for (final m in keys)
          if (!isBlackKey(m) || useful.contains(m)) m: Pitch(m).name(names),
    };
  }

  /// For every note, the time before its key is needed again.
  late final _gaps = () {
    final gaps = <NoteId, double>{};
    final next = <Pitch, double>{};
    for (final n in _notes.reversed) {
      gaps[n.id] = (next[n.pitch] ?? double.infinity) - n.start.value;
      next[n.pitch] = n.start.value;
    }
    return gaps;
  }();

  /// A quarter note is 81 px tall. More if a key repeats so fast that its notes would touch.
  late final double _pixelsPerBeat =
      (_minNote + _noteSpacing) /
      _gaps.values
          .fold(1.0, min)
          .clamp((_minNote + _noteSpacing) / 260, (_minNote + _noteSpacing) / 81);
  static const _minNote = 32.0;
  static const _noteSpacing = 7.0;

  Iterable<FallingNote> _lane(double position) sync* {
    for (final n in _notes) {
      if (game.played.contains(n.id) || game.missed.contains(n.id)) continue;
      // A note touches the keyboard exactly when it must be played.
      final bottom = (n.start.value - position) * _pixelsPerBeat;
      if (bottom > 900 || bottom < -FallingNote.maxHeight) continue;
      yield FallingNote(
        pianoKey: n.pitch.midi,
        position: bottom,
        name: n.pitch.name(names),
        toPlay: game.current.any((c) => c.id == n.id),
        height: min(FallingNote.maxHeight, _gaps[n.id]! * _pixelsPerBeat - _noteSpacing),
      );
    }
  }

  /// With "reduced motion", notes jump from one step to the next instead of sliding.
  double withoutSliding(double position) =>
      game.current.isEmpty ? position : game.current.first.start.value;
}
