import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';

import '../simple_screen.dart';
import 'review_view_model.dart';

/// Tok plays what it read, and shows the page: anything off is heard right away.
TokScreen tracking(PhotoTracking s, ReviewViewModel vm) => simpleScreen(
  name: tr('Listen along with the photo'),
  top: 92,
  space: 16,
  title: ScreenTitle(
    tr('Follow your sheet.'),
    size: 72,
    note: tr('Page {0}, measure {1} of {2}', [s.page + 1, s.measure, s.open.piece.measures.length]),
  ),
  details: [
    TokCard(
      width: 900,
      margins: const EdgeInsets.all(16),
      content: SizedBox(
        height: 360,
        child: PickedImage(
          s.open.photoOf(s.measure) ?? '',
          description: tr('Page {0} of your photos', [s.page + 1]),
        ),
      ),
    ),
  ],
  piano: const WalkingPiano(pose: PianoPose.walking, size: 206),
  keyboard: PlayerKeyboard(states: {for (final h in s.tok) h.midi: PianoKeyState.toPlay}),
  labels: [
    KeyLabel(pianoKey: 47, text: tr('Stop'), action: vm.stop),
    KeyLabel(pianoKey: 65, text: tr('This note is wrong'), main: true, action: vm.report),
  ],
  back: vm.stop,
);
