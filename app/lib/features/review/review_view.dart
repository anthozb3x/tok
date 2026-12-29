import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import '../simple_screen.dart';
import '../language.dart';
import '../settings/settings_view_model.dart';
import '../texts.dart';
import 'review_view_model.dart';
import 'correction_view.dart';
import 'tracking_view.dart';

/// Check and correct: screens 18 and 19.
class ReviewView extends ConsumerStatefulWidget {
  const ReviewView({super.key});

  @override
  ConsumerState<ReviewView> createState() => _ReviewViewState();
}

class _ReviewViewState extends ConsumerState<ReviewView> with SingleTickerProviderStateMixin {
  late final Ticker _images = createTicker((_) {
    _vm.advance();
    if (!_vm.listening) _images.stop();
  });

  ReviewViewModel get _vm => ref.read(reviewProvider.notifier);

  @override
  void dispose() {
    _images.dispose();
    super.dispose();
  }

  void _listen() => _launch(_vm.listen);

  void _launch(VoidCallback listening) {
    listening();
    if (!_images.isActive) _images.start();
  }

  @override
  Widget build(BuildContext context) => switch (ref.watch(reviewProvider)) {
    ClosedReview() => TokScreen(
      title: tr('Checking'),
      header: TokHeader(tab: Tab.repertoire),
    ),
    final Verification v when v.draft != null => correction(
      v,
      _vm,
      names: ref.watch(settingsProvider.select((r) => r.names)),
      spoken: ref.watch(settingsProvider.select(spokenNames)),
    ),
    final Verification v => _verification(v),
    final PhotoTracking s => tracking(s, _vm),
    final FinishedReview f => _finished(f, _vm, follow: () => _launch(_vm.followPhoto)),
  };

  TokScreen _verification(Verification v) => simpleScreen(
    name: tr('Check measure {0}', [v.doubt.measure]),
    top: 92,
    space: 24,
    title: ScreenTitle(
      _question(v),
      above: tr('Doubt {0} of {1}, measure {2}, {3}', [
        v.rank,
        v.total,
        v.doubt.measure,
        _hand(v.doubt),
      ]),
      size: 88,
      phrase: v.message,
    ),
    details: [
      IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 24,
          children: [
            if (v.open.photoOf(v.doubt.measure) case final photo?) _photo(photo),
            _reading(v),
          ],
        ),
      ),
    ],
    piano: const WalkingPiano(size: 206),
    keyboard: PlayerKeyboard(states: {for (final h in v.tok) h.midi: PianoKeyState.toPlay}),
    labels: [
      KeyLabel(pianoKey: 40, text: tr('To the book'), action: _vm.quit),
      KeyLabel(pianoKey: 47, text: tr('Listen to the measure'), action: _listen),
      KeyLabel(pianoKey: 57, text: tr('It’s fine as it is'), action: _vm.confirm),
      KeyLabel(pianoKey: 69, text: tr('Correct it'), main: true, action: _vm.correct),
    ],
    back: _vm.quit,
  );
}

String _hand(Doubt d) => d.hand == Hand.right ? tr('right hand') : tr('left hand');

/// The reason for the doubt, in one sentence.
String _question(Verification v) {
  final doubt = v.doubt;
  switch (doubt.kind) {
    case DoubtKind.reported:
      return tr('Does a note sound wrong?');
    case DoubtKind.accidental:
      return tr('This accidental surprises me.');
    case DoubtKind.rhythm:
      final (found, expected) = (doubt.found, doubt.expected);
      if (found == null || expected == null) return tr('The rhythm doesn’t add up.');
      final gap = (expected.value - found.value) / v.measure.oneBeat.value;
      return gap > 0 ? tr('{0} missing.', [_time(gap)]) : tr('{0} too many.', [_time(-gap)]);
  }
}

String _time(double beats) => switch (beats) {
  0.25 => tr('A quarter of a beat'),
  0.5 => tr('Half a beat'),
  1 => tr('One beat'),
  _ => tr('{0} beats', [decimal(beats)]),
};

Widget _photo(String photo) => TokCard(
  width: 520,
  content: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 14,
    children: [
      TokText(tr('Your photo'), role: TextRole.title),
      SizedBox(
        height: 240,
        width: 460,
        child: PickedImage(photo, description: tr('The page you took a photo of')),
      ),
    ],
  ),
);

Widget _reading(Verification v) {
  final doubt = v.doubt;
  final page = v.open.drawings.pages.elementAtOrNull(v.passage.number - 1);
  final (found, expected) = (doubt.found, doubt.expected);
  final oneBeat = v.measure.oneBeat.value;
  return TokCard(
    width: 520,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        TokText(tr('What I read'), role: TextRole.title),
        if (page != null)
          SizedBox(
            height: 170,
            width: 460,
            child: DrawnSheet(
              drawing: readVerovioDrawing(page),
              description: tr('Measure {0} as I read it', [doubt.measure]),
              singleMeasure: doubt.measure - v.passage.first,
              states: {if (doubt.note != null) doubt.note!.value: NoteState.doubtful},
              steps: [
                for (final n in v.open.piece.notesOf(v.passage))
                  if (n.measure == doubt.measure && v.tok.contains(n.pitch)) n.id.value,
              ].take(1).toList(),
            ),
          ),
        if (found != null && expected != null)
          Row(
            spacing: 14,
            children: [
              BeatBoxes(found: found.value / oneBeat, expected: expected.value / oneBeat),
              Flexible(
                child: TokText(
                  tr('{0} beats of {1}', [
                    decimal(found.value / oneBeat),
                    decimal(expected.value / oneBeat),
                  ]),
                  role: TextRole.loud,
                ),
              ),
            ],
          ),
      ],
    ),
  );
}

TokScreen _finished(FinishedReview f, ReviewViewModel vm, {required VoidCallback follow}) =>
    simpleScreen(
      name: tr('All checked'),
      title: ScreenTitle(
        tr('All checked.'),
        phrase: f.message ?? tr('“{0}” is ready to be engraved.', [f.open.piece.title]),
      ),
      labels: [
        if (f.open.corrected)
          KeyLabel(pianoKey: 50, text: tr('Undo the last correction'), action: vm.undoCorrection),
        if (f.open.photos.isEmpty)
          KeyLabel(pianoKey: 69, text: tr('To the book'), main: true, action: vm.quit)
        else ...[
          KeyLabel(pianoKey: 62, text: tr('To the book'), action: vm.quit),
          KeyLabel(
            pianoKey: 74,
            text: tr('Listen along with the photo'),
            main: true,
            action: follow,
          ),
        ],
      ],
      back: vm.quit,
    );
