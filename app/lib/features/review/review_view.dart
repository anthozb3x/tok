import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import '../simple_screen.dart';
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
    ClosedReview() => const TokScreen(
      title: 'Vérification',
      header: TokHeader(tab: Tab.repertoire),
    ),
    final Verification v when v.draft != null => correction(
      v,
      _vm,
      names: ref.watch(settingsProvider.select((r) => r.names)),
    ),
    final Verification v => _verification(v),
    final PhotoTracking s => tracking(s, _vm),
    final FinishedReview f => _finished(f, _vm, follow: () => _launch(_vm.followPhoto)),
  };

  TokScreen _verification(Verification v) => simpleScreen(
    name: 'Vérifier la mesure ${v.doubt.measure}',
    top: 92,
    space: 24,
    title: ScreenTitle(
      _question(v),
      above: 'Doute ${v.rank} sur ${v.total}, mesure ${v.doubt.measure}, ${_hand(v.doubt)}',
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
      KeyLabel(pianoKey: 40, text: 'Au livre', action: _vm.quit),
      KeyLabel(pianoKey: 47, text: 'Écouter la mesure', action: _listen),
      KeyLabel(pianoKey: 57, text: 'C’est bon comme ça', action: _vm.confirm),
      KeyLabel(pianoKey: 69, text: 'Corriger', main: true, action: _vm.correct),
    ],
    back: _vm.quit,
  );
}

String _hand(Doubt d) => d.hand == Hand.right ? 'main droite' : 'main gauche';

/// The reason for the doubt, in one sentence.
String _question(Verification v) {
  final doubt = v.doubt;
  switch (doubt.kind) {
    case DoubtKind.reported:
      return 'Une note sonne faux ?';
    case DoubtKind.accidental:
      return 'Cette altération m’étonne.';
    case DoubtKind.rhythm:
      final (found, expected) = (doubt.found, doubt.expected);
      if (found == null || expected == null) return 'Le rythme ne tombe pas juste.';
      final gap = (expected.value - found.value) / v.measure.oneBeat.value;
      return gap > 0 ? 'Il manque ${_time(gap)}.' : 'Il y a ${_time(-gap)} en trop.';
  }
}

String _time(double beats) => switch (beats) {
  0.25 => 'un quart de temps',
  0.5 => 'un demi-temps',
  1 => 'un temps',
  _ => '${decimal(beats)} temps',
};

Widget _photo(String photo) => TokCard(
  width: 520,
  content: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 14,
    children: [
      const TokText('Ta photo', role: TextRole.title),
      SizedBox(
        height: 240,
        width: 460,
        child: PickedImage(photo, description: 'La page que tu as prise en photo'),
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
        const TokText('Ce que j’ai lu', role: TextRole.title),
        if (page != null)
          SizedBox(
            height: 170,
            width: 460,
            child: DrawnSheet(
              drawing: readVerovioDrawing(page),
              description: 'Mesure ${doubt.measure} telle que lue',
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
                  '${decimal(found.value / oneBeat)} temps '
                  'sur ${decimal(expected.value / oneBeat)}',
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
      name: 'Tout est vérifié',
      title: ScreenTitle(
        'Tout est vérifié.',
        phrase: f.message ?? '« ${f.open.piece.title} » est prêt à être gravé.',
      ),
      labels: [
        if (f.open.corrected)
          KeyLabel(pianoKey: 50, text: 'Annuler la dernière correction', action: vm.undoCorrection),
        if (f.open.photos.isEmpty)
          KeyLabel(pianoKey: 69, text: 'Au livre', main: true, action: vm.quit)
        else ...[
          KeyLabel(pianoKey: 62, text: 'Au livre', action: vm.quit),
          KeyLabel(pianoKey: 74, text: 'Écouter en suivant la photo', main: true, action: follow),
        ],
      ],
      back: vm.quit,
    );
