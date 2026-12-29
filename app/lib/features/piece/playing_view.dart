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

/// Écouter, apprendre et prise : la même vue, seul l'état change.
class GameView {
  GameView(this.loaded, this.game, this.vm, {required this.names, required this.span});

  final LoadedPiece loaded;
  final Playing game;
  final PieceViewModel vm;
  final NoteNames names;

  /// Les touches du vrai clavier.
  final KeySpan span;

  /// Les notes que l'utilisateur joue, ou entend.
  late final _notes = [
    for (final n in loaded.piece.notesOf(loaded.passage))
      if (loaded.hands.includes(n.hand) && !n.grace) n,
  ];

  double get _tempo => loaded.speed.de(loaded.piece.tempo).perMinute;

  TokScreen screen({required double position}) =>
      game.mode == Mode.listen ? _listening() : _game(position);

  TokScreen _listening() => TokScreen(
    title: 'Écoute du passage ${loaded.number}',
    header: pieceHeader(loaded, vm),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 28,
      children: [
        RibbonCard(loaded: loaded, game: game),
        ScreenTitle(
          'Écoute d’abord.',
          phrase:
              'Passage ${loaded.number}, ${loaded.hands.text.toLowerCase()}. '
              'Je joue, tu regardes les touches.',
        ),
      ],
    ),
    piano: WalkingPiano(
      pose: game.finished ? PianoPose.waiting : PianoPose.walking,
      tempo: _tempo,
      size: 300,
    ),
    labels: [
      KeyLabel(pianoKey: 47, text: 'Au livre', action: vm.atBook),
      KeyLabel(pianoKey: 57, text: 'Réécouter', action: vm.listen),
      KeyLabel(pianoKey: 71, text: 'À toi de jouer', main: true, action: vm.learn),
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
      title: '${game.mode == Mode.take ? 'Prise' : 'Apprendre'}, passage ${loaded.number}',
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
        TokButton('Au livre', style: TokButtonStyle.full, action: vm.atBook),
        TokButton('Pause', style: TokButtonStyle.light, action: vm.pause),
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

  /// La partition se trompe parfois plus que le joueur. Un fichier MIDI ne se corrige pas.
  Widget? get _report => loaded.desk.open.correctable && !game.finished
      ? TokButton('Cette note est fausse', action: vm.report)
      : null;

  /// Une ligne sous la partition : le décompte, puis ce qu'il faut chercher.
  String get _instruction {
    final countIn = game.countIn;
    final index = game.index;
    if (countIn != null) return '$countIn';
    if (index == null) return loaded.message ?? '';
    if (index.isEmpty) return 'Rien à jouer là.';
    return 'Cherche ${enumerate(index.map((h) => spokenName(h, names)).toSet())}.';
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

  /// Les noires n'ont un nom que si elles sont à jouer : la place manque.
  Map<int, String> _name(Iterable<int> keys) {
    final useful = {for (final n in _notes) n.pitch.midi};
    return {
      if (names != NoteNames.none)
        for (final m in keys)
          if (!isBlackKey(m) || useful.contains(m)) m: Pitch(m).name(names),
    };
  }

  /// Pour chaque note, le temps avant que sa touche resserve.
  late final _gaps = () {
    final gaps = <NoteId, double>{};
    final next = <Pitch, double>{};
    for (final n in _notes.reversed) {
      gaps[n.id] = (next[n.pitch] ?? double.infinity) - n.start.value;
      next[n.pitch] = n.start.value;
    }
    return gaps;
  }();

  /// Une noire fait 81 px. Plus si une touche se répète si vite que ses notes se toucheraient.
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
      // Une note touche le clavier pile quand il faut la jouer.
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

  /// Avec « moins d'animations », les notes sautent d'un pas à l'autre au lieu de glisser.
  double withoutSliding(double position) =>
      game.current.isEmpty ? position : game.current.first.start.value;
}
