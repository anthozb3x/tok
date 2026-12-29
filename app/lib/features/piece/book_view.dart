import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import '../texts.dart';
import 'guide_view_model.dart';
import 'piece_state.dart';
import 'piece_view_model.dart';
import 'passage_sheet.dart';

/// The book: one passage per double page. [offKeyboard] notes need a key the player's keyboard
/// does not have.
TokScreen book(
  LoadedPiece loaded,
  PieceViewModel vm, {
  required VoidCallback guide,
  required VoidCallback verify,
  int offKeyboard = 0,
}) => TokScreen(
  title: tr('{0}, passage {1}', [loaded.piece.title, loaded.number]),
  header: pieceHeader(loaded, vm),
  content: _Content(
    loaded: loaded,
    message: loaded.doubt != null
        ? tr('One measure needs checking before you can engrave this passage.')
        : offKeyboard == 0
        ? null
        : trn(
            offKeyboard,
            'Your keyboard is too short for this passage: {0} note has no key.',
            'Your keyboard is too short for this passage: {0} notes have no key.',
          ),
  ),
  corner: [
    TokButton(
      tr('Listen straight through'),
      style: TokButtonStyle.light,
      action: vm.listenStraight,
    ),
    if (loaded.doubt case final doubt?)
      TokButton(
        tr('Check measure {0}', [doubt.measure]),
        style: TokButtonStyle.light,
        action: verify,
      ),
  ],
  // Seven labels: the piano makes room for them, even in a small window with large text.
  piano: const WalkingPiano(size: 190),
  labels: [
    KeyLabel(pianoKey: 40, text: tr('Previous page'), action: vm.previousPage),
    KeyLabel(pianoKey: 47, text: tr('Next page'), action: vm.nextPage),
    KeyLabel(pianoKey: 53, text: tr('Listen'), action: vm.listen),
    KeyLabel(pianoKey: 60, text: tr('Learn'), main: true, action: vm.learn),
    KeyLabel(pianoKey: 67, text: tr('Take'), main: true, action: vm.take),
    KeyLabel(pianoKey: 74, text: tr(loaded.hands.text), action: vm.changeHands),
    KeyLabel(pianoKey: 81, text: tr('Guide me'), action: guide),
  ],
  shortcuts: {
    const SingleActivator(LogicalKeyboardKey.arrowLeft): vm.previousPage,
    const SingleActivator(LogicalKeyboardKey.arrowRight): vm.nextPage,
  },
);

/// A take has just been engraved: the same book, on an ink background. Guided, [next] starts
/// on its own.
TokScreen engraved(
  LoadedPiece loaded,
  EngravedTake phase,
  PieceViewModel vm,
  GuideViewModel guide, {
  PassageStep? next,
}) {
  final best = phase.best;
  final news = [
    if (best != null)
      tr('{0} this time. Your best take stays: {1}.', [
        percent(phase.take.score.value),
        percent(best.score.value),
      ]),
    if (next != null)
      tr('Next: passage {0}, {1}.', [next.passage, tr(next.hands.text).toLowerCase()]),
  ];
  return TokScreen(
    title: tr('Passage {0} engraved', [loaded.number]),
    header: pieceHeader(loaded, vm),
    inverse: true,
    content: _Content(loaded: loaded, trace: true, message: news.isEmpty ? null : news.join(' ')),
    piano: const WalkingPiano(pose: PianoPose.jump),
    keyboard: const PlayerKeyboard(wave: true),
    labels: next == null
        ? [KeyLabel(pianoKey: 60, text: tr('Next passage'), main: true, action: vm.nextPassage)]
        : [
            KeyLabel(pianoKey: 50, text: tr('Stay here'), action: guide.stay),
            KeyLabel(pianoKey: 62, text: tr('Carry on'), main: true, action: guide.carryOn),
          ],
  );
}

TokHeader pieceHeader(LoadedPiece loaded, PieceViewModel vm) =>
    TokHeader(tab: Tab.piece, tempo: loaded.speed.percent, onTempo: vm.changeSpeed);

/// The grooves of the disc, one per passage.
List<Groove?> groovesOf(Disc disc) => [
  for (var p = 1; p <= disc.passages; p++)
    if (disc.take(p) case final take?) [for (final i in take.velocities) i.value] else null,
];

class _Content extends StatelessWidget {
  const _Content({required this.loaded, this.trace = false, this.message});

  final LoadedPiece loaded;
  final bool trace;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final disc = loaded.desk.disc;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 28,
      children: [
        ScreenTitle(
          tr('{0} of {1}', [disc.engraved, disc.passages]),
          size: 92,
          note: loaded.message ?? message ?? tr('passages engraved'),
        ),
        OpenBook(
          number: loaded.number,
          left: _PassagePage(loaded: loaded, trace: trace),
          right: PassageSheet(loaded: loaded),
        ),
      ],
    );
  }
}

class _PassagePage extends StatelessWidget {
  const _PassagePage({required this.loaded, required this.trace});

  final LoadedPiece loaded;
  final bool trace;

  @override
  Widget build(BuildContext context) {
    final passage = loaded.passage;
    final take = loaded.desk.disc.take(loaded.number);
    final done = loaded.desk.disc.handsOf(loaded.number);
    final measures = passage.first == passage.last
        ? tr('Measure {0}', [passage.first])
        : tr('Measures {0} to {1}', [passage.first, passage.last]);
    return Stack(
      fit: StackFit.expand,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TokText(tr('Passage {0}', [loaded.number]), role: TextRole.title, size: 50),
            TokText('$measures\n${tr((take?.hands ?? loaded.hands).text)}', role: TextRole.note),
            if (done.isNotEmpty)
              SizedBox(
                width: 172,
                child: TokText(
                  tr('Done: {0}', [enumerate(done.map((h) => tr(h.text).toLowerCase()))]),
                  role: TextRole.note,
                ),
              ),
            const Spacer(),
            // The disc takes the other half of the page.
            SizedBox(
              width: 172,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.bottomLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TokText(
                      take == null ? tr('To engrave') : percent(take.score.value),
                      role: TextRole.figure,
                    ),
                    TokText(
                      take == null ? tr('no take yet') : tr('of notes correct'),
                      role: TextRole.note,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: DrawnDisc(
            grooves: groovesOf(loaded.desk.disc),
            last: take == null ? null : loaded.number - 1,
            trace: trace,
          ),
        ),
      ],
    );
  }
}
