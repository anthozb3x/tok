import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart';

import '../texts.dart';
import 'book_view.dart';
import 'piece_state.dart';
import 'piece_view_model.dart';
import 'passage_sheet.dart';

const _header = TokHeader(tab: Tab.piece);

/// The tempos offered while paused.
const _tempos = [50, 60, 70, 80, 100];

typedef _Next = (String text, VoidCallback action);

/// The shape all stops share: a big word, a sentence, something to see or adjust, three ways
/// on.
TokScreen _stopScreen({
  required String title,
  required String word,
  required String phrase,
  required List<Widget> details,
  required WalkingPiano piano,
  required PieceViewModel vm,
  required _Next other,
  required _Next main,
  VoidCallback? skip,
  TokHeader header = _header,
  Map<ShortcutActivator, VoidCallback> shortcuts = const {},
}) => TokScreen(
  title: title,
  header: header,
  top: 104,
  content: Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 28,
    children: [
      ScreenTitle(word, size: 120, phrase: phrase),
      ...details,
    ],
  ),
  piano: piano,
  labels: [
    KeyLabel(pianoKey: skip == null ? 47 : 40, text: tr('To the book'), action: vm.atBook),
    if (skip != null) KeyLabel(pianoKey: 48, text: tr('Move on anyway'), action: skip),
    KeyLabel(pianoKey: 57, text: other.$1, action: other.$2),
    KeyLabel(pianoKey: 69, text: main.$1, main: true, action: main.$2),
  ],
  shortcuts: shortcuts,
);

TokScreen pause(LoadedPiece loaded, Paused phase, PieceViewModel vm) =>
    phase.unplugged ? _unplugged(phase, vm) : _pause(loaded, phase, vm);

TokScreen _pause(LoadedPiece loaded, Paused phase, PieceViewModel vm) => _stopScreen(
  title: tr('Pause'),
  word: tr('Paused.'),
  phrase: tr('Passage {0}, measure {1}. Pick up wherever you like.', [
    loaded.number,
    phase.measure,
  ]),
  details: [
    TokCard(
      width: 860,
      margins: TokCard.narrow,
      content: SettingsList(
        lines: [
          SettingLine(
            title: tr('Tempo'),
            hint: tr('Go slowly, that’s how it sinks in.'),
            control: SegmentedChoice(
              name: tr('Tempo'),
              choice: [for (final t in _tempos) percent(t)],
              active: _tempos.indexOf(loaded.speed.percent),
              onChoice: (i) => vm.changeSpeed(Speed(_tempos[i])),
            ),
          ),
          SettingLine(
            title: tr('Hands'),
            control: SegmentedChoice(
              name: tr('Hands'),
              choice: [tr('Right'), tr('Left'), tr('Both')],
              active: loaded.hands.index,
              onChoice: (i) => vm.changeHands(PlayedHands.values[i]),
            ),
          ),
        ],
      ),
    ),
  ],
  piano: const WalkingPiano(size: 240),
  vm: vm,
  other: (tr('Start over'), vm.restart),
  main: (tr('Resume'), vm.resume),
  shortcuts: {const SingleActivator(LogicalKeyboardKey.escape): vm.resume},
);

TokScreen _unplugged(Paused phase, PieceViewModel vm) => TokScreen(
  title: tr('Keyboard unplugged'),
  header: const TokHeader(tab: Tab.piece, keyboardStatus: KeyboardStatus.none),
  top: 116,
  content: Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 28,
    children: [
      ScreenTitle(
        tr('Your keyboard is gone.'),
        phrase: tr('I’ve paused, nothing is lost. Plug it back in and we pick up at measure {0}.', [
          phase.measure,
        ]),
      ),
      const DrawnTake(unplugged: true),
    ],
  ),
  piano: const WalkingPiano(pose: PianoPose.asleep, size: 270),
  keyboard: const PlayerKeyboard(off: true),
  labels: [
    KeyLabel(pianoKey: 47, text: tr('To the book'), action: vm.atBook),
    KeyLabel(pianoKey: 67, text: tr('Play with the PC keyboard'), main: true, action: vm.resume),
  ],
);

TokScreen summary(
  LoadedPiece loaded,
  AtSummary phase,
  PieceViewModel vm, {
  required VoidCallback verify,
  VoidCallback? skip,
}) => switch (phase) {
  AtSummary(mode: Mode.take, :final result) =>
    result.score.engraves && loaded.doubt != null
        ? _held(loaded, phase, vm, loaded.doubt!, verify, skip)
        : _almost(loaded, phase, vm, skip),
  _ => _learned(loaded, phase, vm, skip),
};

/// The take is good, but the sheet may be wrong.
TokScreen _held(
  LoadedPiece loaded,
  AtSummary phase,
  PieceViewModel vm,
  Doubt doubt,
  VoidCallback verify,
  VoidCallback? skip,
) => _stopScreen(
  title: tr('Take passed, to check'),
  word: tr('Well played.'),
  phrase: tr('{0}, but I’m not engraving it: I’m not sure I read measure {1} correctly.', [
    percent(phase.result.score.value),
    doubt.measure,
  ]),
  details: [RibbonCard(loaded: loaded, highlightedMeasure: doubt.measure)],
  piano: const WalkingPiano(size: 270),
  vm: vm,
  other: (tr('Start over'), vm.restart),
  main: (tr('Check measure {0}', [doubt.measure]), verify),
  skip: skip,
);

TokScreen _almost(LoadedPiece loaded, AtSummary phase, PieceViewModel vm, VoidCallback? skip) {
  final r = phase.result;
  final measure = r.stuckMeasure;
  final correct = trn(r.correct, '{0} correct note of {1}', '{0} correct notes of {1}', [
    r.notes.length,
  ]);
  final mistakes = r.mistakes == 0
      ? ''
      : trn(r.mistakes, ' and {0} wrong note', ' and {0} wrong notes');
  final stuck = measure == null ? '' : tr(' You get stuck at measure {0}.', [measure]);
  // With too many wrong notes, even playing everything is not enough.
  final need = r.correctToEngrave > r.correct
      ? tr('you need {0}', [r.correctToEngrave])
      : tr('that’s too many');
  return _stopScreen(
    title: tr('Take failed'),
    word: tr('Almost.'),
    phrase: '$correct$mistakes, $need.$stuck',
    details: [
      RibbonCard(
        loaded: loaded,
        missed: {for (final n in r.missed) n.id},
        highlightedMeasure: measure,
      ),
      if (r.missed.isNotEmpty)
        TokText(tr('The striped notes need more work.'), role: TextRole.note),
    ],
    piano: const WalkingPiano(pose: PianoPose.failed, size: 270),
    vm: vm,
    other: (tr('Start all over'), vm.restart),
    main: (
      measure == null ? tr('Work on the passage') : tr('Work on measure {0}', [measure]),
      () => vm.learn(measure: measure),
    ),
    skip: skip,
  );
}

TokScreen _learned(LoadedPiece loaded, AtSummary phase, PieceViewModel vm, VoidCallback? skip) {
  final r = phase.result;
  final mistakes = r.mistakes == 0
      ? tr('No wrong notes.')
      : trn(r.mistakes, '{0} wrong note.', '{0} wrong notes.');
  return _stopScreen(
    title: tr('Passage learned'),
    header: pieceHeader(loaded, vm),
    word: tr('It’s sinking in.'),
    phrase: tr('{0}. {1} Now, try a take.', [percent(r.score.value), mistakes]),
    details: [RibbonCard(loaded: loaded)],
    piano: const WalkingPiano(size: 270),
    vm: vm,
    other: (tr('Start over'), vm.restart),
    main: (tr('Try a take'), vm.take),
    skip: skip,
  );
}

TokScreen allEngraved(LoadedPiece loaded, PieceViewModel vm, {required VoidCallback otherPiece}) {
  final disc = loaded.desk.disc;
  return TokScreen(
    title: tr('All engraved'),
    header: _header,
    top: 108,
    inverse: true,
    content: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 64,
      children: [
        DrawnDisc(
          grooves: groovesOf(disc),
          size: 400,
          contour: true,
          trace: true,
          last: loaded.number - 1,
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 24,
          children: [
            ScreenTitle(
              tr('All\nengraved.'),
              size: 124,
              alignment: TextAlign.start,
              phrase: tr('{0}, the whole piece. Play it for someone.', [loaded.piece.title]),
            ),
            SizedBox(
              width: 620,
              child: Wrap(
                spacing: 32,
                runSpacing: 12,
                children: [
                  for (final MapEntry(key: p, value: groove) in disc.grooves.entries)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TokText(tr('Passage {0}', [p]), role: TextRole.note),
                        TokText(percent(groove.take.score.value), role: TextRole.figure),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
    piano: const WalkingPiano(pose: PianoPose.jump, size: 230),
    keyboard: const PlayerKeyboard(wave: true),
    labels: [
      KeyLabel(pianoKey: 52, text: tr('Replay my takes'), action: vm.replayTakes),
      KeyLabel(pianoKey: 67, text: tr('Choose another piece'), main: true, action: otherPiece),
    ],
  );
}
