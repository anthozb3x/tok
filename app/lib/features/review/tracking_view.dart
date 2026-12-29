import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';

import '../simple_screen.dart';
import 'review_view_model.dart';

/// Tok joue ce qu'il a lu, et montre la page : on entend tout de suite ce qui cloche.
TokScreen tracking(PhotoTracking s, ReviewViewModel vm) => simpleScreen(
  name: 'Écouter en suivant la photo',
  top: 92,
  space: 16,
  title: ScreenTitle(
    'Suis ta feuille.',
    size: 72,
    note: 'Page ${s.page + 1}, mesure ${s.measure} sur ${s.open.piece.measures.length}',
  ),
  details: [
    TokCard(
      width: 900,
      margins: const EdgeInsets.all(16),
      content: SizedBox(
        height: 360,
        child: PickedImage(
          s.open.photoOf(s.measure) ?? '',
          description: 'La page ${s.page + 1} que tu as prise en photo',
        ),
      ),
    ),
  ],
  piano: const WalkingPiano(pose: PianoPose.walking, size: 206),
  keyboard: PlayerKeyboard(states: {for (final h in s.tok) h.midi: PianoKeyState.toPlay}),
  labels: [
    KeyLabel(pianoKey: 47, text: 'Arrêter', action: vm.stop),
    KeyLabel(pianoKey: 65, text: 'Cette note est fausse', main: true, action: vm.report),
  ],
  back: vm.stop,
);
