import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import '../simple_screen.dart';
import '../piece/book_view.dart';
import '../navigation/navigation_view_model.dart';
import '../texts.dart';
import 'progress_view_model.dart';

const _header = TokHeader(tab: Tab.progress);
List<String> get _days => [
  tr('Mon'),
  tr('Tue'),
  tr('Wed'),
  tr('Thu'),
  tr('Fri'),
  tr('Sat'),
  tr('Sun'),
];

/// What the card can show without scrolling.
const _visiblePieces = 3;

class ProgressView extends ConsumerWidget {
  const ProgressView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(progressProvider).value;
    if (state == null) return TokScreen(title: tr('Progress'), header: _header);
    final vm = ref.read(progressProvider.notifier);
    final next = state.last ?? state.pieces.firstOrNull;
    void carryOn() => next == null
        ? ref.read(navigationProvider.notifier).go(const RepertoireLocation())
        : vm.open(next);
    return state.empty ? _invitation(state, carryOn) : _progress(state, vm, next, carryOn);
  }
}

String? _alert(ProgressState state) =>
    state.damaged.isEmpty ? null : tr('A progress file was unreadable. I set it aside.');

TokScreen _invitation(ProgressState state, VoidCallback carryOn) => simpleScreen(
  name: tr('Progress'),
  header: _header,
  title: ScreenTitle(
    tr('It all starts here.'),
    phrase:
        _alert(state) ??
        tr('Engrave a first passage. Your discs and your minutes at the piano will show up here.'),
  ),
  details: const [
    DrawnDisc(grooves: [null, null, null, null], size: 240),
  ],
  piano: const WalkingPiano(size: 206),
  labels: [KeyLabel(pianoKey: 65, text: tr('Play a first passage'), main: true, action: carryOn)],
);

TokScreen _progress(
  ProgressState state,
  ProgressViewModel vm,
  Shelving? next,
  VoidCallback carryOn,
) => simpleScreen(
  name: tr('Progress'),
  header: _header,
  top: 98,
  title: ScreenTitle(
    trn(state.engraved, '{0} passage engraved', '{0} passages engraved'),
    size: 92,
    note: _alert(state),
  ),
  details: [
    IntrinsicHeight(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          TokCard(
            width: 600,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TokText(tr('This week'), role: TextRole.title),
                TokText(tr('{0} at the piano', [duration(state.total)]), role: TextRole.note),
                const SizedBox(height: 16),
                PianoWeek(
                  days: [
                    for (final (day, time) in state.week)
                      (name: _days[day.weekday - 1], minutes: minutes(time), time: duration(time)),
                  ],
                ),
              ],
            ),
          ),
          TokCard(
            width: 470,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TokText(tr('Your pieces'), role: TextRole.title),
                for (final m in state.pieces.take(_visiblePieces))
                  PieceLine(
                    title: m.card.title,
                    detail: _detail(m.disc),
                    grooves: groovesOf(m.disc),
                    action: () => vm.open(m),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  ],
  piano: const WalkingPiano(size: 206),
  labels: [
    KeyLabel(
      pianoKey: 65,
      text: next == null ? tr('Choose a piece') : _resume(next.card.title),
      main: true,
      action: carryOn,
    ),
  ],
);

/// A title too long for a label is left out: it is already at the top of the list.
String _resume(String title) =>
    title.length > 28 ? tr('Resume this piece') : tr('Resume “{0}”', [title]);

String _detail(Disc disc) {
  if (disc.engraved == 0) return tr('Not started');
  final passages = passagesEngraved(disc.engraved, disc.passages);
  return disc.complete
      ? tr('{0}, the whole piece', [passages])
      : tr('{0}, best take {1}', [passages, percent(disc.bestScore!.value)]);
}
