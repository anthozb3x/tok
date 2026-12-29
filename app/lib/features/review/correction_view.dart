import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import '../simple_screen.dart';
import '../texts.dart';
import 'review_view_model.dart';

const _names = ['Ronde', 'Blanche', 'Noire', 'Croche'];

/// L'écran 19 : on choisit une note, on joue la bonne, on choisit sa durée.
TokScreen correction(Verification v, ReviewViewModel vm, {required NoteNames names}) {
  final b = v.draft!;
  final note = b.note;
  final duration = note?.duration.value ?? 1;
  final dotted = Draft.figures.any((f) => f.value * 1.5 == duration);
  final simple = dotted ? duration / 1.5 : duration;
  final expected = v.measure.expectedDuration;
  return simpleScreen(
    name: 'Corriger la mesure ${b.measure}',
    top: 92,
    title: ScreenTitle(
      note?.pitch == null ? 'Joue une note.' : 'Joue la bonne note.',
      above: 'Mesure ${b.measure}, ${b.hand == Hand.right ? 'main droite' : 'main gauche'}',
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
                    name: n.pitch == null ? 'silence' : spokenName(n.pitch!, names),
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
            dotted ? 'Enlever le point' : 'Pointer',
            style: TokButtonStyle.light,
            action: () => vm.changeDuration(Beat(dotted ? simple : duration * 1.5)),
          ),
          TokButton(
            'Ajouter une note',
            style: TokButtonStyle.light,
            action: () => vm.edit((b) => b.add()),
          ),
          TokButton(
            'Supprimer la note',
            style: TokButtonStyle.light,
            action: () => vm.edit((b) => b.delete()),
          ),
        ],
      ),
      TokText(
        v.busy
            ? 'J’écris et je redessine.'
            : v.message ??
                  'Appuie sur ton clavier pour changer la note, puis choisis sa durée. '
                      '${_filling(b, v.measure)}',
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
      KeyLabel(pianoKey: 47, text: b.previous == null ? 'Retour' : 'Annuler', action: vm.cancel),
      KeyLabel(pianoKey: 55, text: 'Mettre un silence', action: () => vm.edit((b) => b.putRest())),
      KeyLabel(pianoKey: 72, text: 'Valider la mesure', main: true, action: vm.confirmMeasure),
    ],
    back: vm.cancel,
  );
}

String _filling(Draft b, Measure measure) {
  final beats = b.filled.value / measure.oneBeat.value;
  return '${decimal(beats)} temps sur ${measure.beats}.';
}
