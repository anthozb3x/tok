import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import '../simple_screen.dart';
import '../texts.dart';
import 'review_view_model.dart';

List<String> get _names => [tr('Whole'), tr('Half'), tr('Quarter'), tr('Eighth')];

/// Screen 19: choose a note, play the right one, choose its duration.
TokScreen correction(
  Verification v,
  ReviewViewModel vm, {
  required NoteNames names,
  required NoteNames spoken,
}) {
  final b = v.draft!;
  final note = b.note;
  final duration = note?.duration.value ?? 1;
  final dotted = Draft.figures.any((f) => f.value * 1.5 == duration);
  final simple = dotted ? duration / 1.5 : duration;
  final expected = v.measure.expectedDuration;
  return simpleScreen(
    name: tr('Correct measure {0}', [b.measure]),
    top: 92,
    title: ScreenTitle(
      note?.pitch == null ? tr('Play a note.') : tr('Play the right note.'),
      above: tr('Measure {0}, {1}', [
        b.measure,
        b.hand == Hand.right ? tr('right hand') : tr('left hand'),
      ]),
      size: 96,
    ),
    details: [
      TokCard(
        content: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 28,
          children: [
            EditableMeasure(
              notes: [
                for (final n in b.notes)
                  (
                    midi: n.pitch?.midi,
                    start: n.start.value,
                    duration: n.duration.value,
                    name: n.pitch == null ? tr('rest') : n.pitch!.name(spoken),
                  ),
              ],
              chosen: b.chosen,
              beats: expected.value,
              low: b.hand == Hand.left,
              onChoice: vm.choose,
            ),
            Row(
              spacing: 8,
              children: [
                for (final (i, figure) in Draft.figures.indexed)
                  FigureButton(
                    duration: figure.value,
                    name: _names[i],
                    chosen: simple == figure.value,
                    action: () => vm.changeDuration(figure),
                  ),
              ],
            ),
          ],
        ),
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          TokButton(
            dotted ? tr('Remove the dot') : tr('Dot it'),
            style: TokButtonStyle.light,
            action: () => vm.changeDuration(Beat(dotted ? simple : duration * 1.5)),
          ),
          TokButton(
            tr('Add a note'),
            style: TokButtonStyle.light,
            action: () => vm.edit((b) => b.add()),
          ),
          TokButton(
            tr('Delete the note'),
            style: TokButtonStyle.light,
            action: () => vm.edit((b) => b.delete()),
          ),
        ],
      ),
      TokText(
        v.busy
            ? tr('I’m writing and redrawing.')
            : v.message ??
                  tr(
                    'Press a key on your keyboard to change the note, then choose its duration. {0}',
                    [_filling(b, v.measure)],
                  ),
        role: TextRole.loud,
      ),
    ],
    piano: const WalkingPiano(size: 236),
    freeKeyboard: true,
    keyboard: PlayerKeyboard(
      states: {?note?.pitch?.midi: PianoKeyState.toPlay},
      names: {if (note?.pitch case final h?) h.midi: h.name(names)},
    ),
    labels: [
      KeyLabel(pianoKey: 47, text: b.previous == null ? tr('Back') : tr('Undo'), action: vm.cancel),
      KeyLabel(pianoKey: 55, text: tr('Put a rest'), action: () => vm.edit((b) => b.putRest())),
      KeyLabel(
        pianoKey: 72,
        text: tr('Confirm the measure'),
        main: true,
        action: vm.confirmMeasure,
      ),
    ],
    back: vm.cancel,
  );
}

String _filling(Draft b, Measure measure) {
  final beats = b.filled.value / measure.oneBeat.value;
  return tr('{0} beats of {1}.', [decimal(beats), measure.beats]);
}
