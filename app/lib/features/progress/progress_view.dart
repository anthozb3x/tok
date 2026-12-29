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
const _days = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];

/// Ce que la carte peut montrer sans défiler.
const _visiblePieces = 3;

class ProgressView extends ConsumerWidget {
  const ProgressView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(progressProvider).value;
    if (state == null) return const TokScreen(title: 'Progrès', header: _header);
    final vm = ref.read(progressProvider.notifier);
    final next = state.last ?? state.pieces.firstOrNull;
    void carryOn() => next == null
        ? ref.read(navigationProvider.notifier).go(const RepertoireLocation())
        : vm.open(next);
    return state.empty ? _invitation(state, carryOn) : _progress(state, vm, next, carryOn);
  }
}

String? _alert(ProgressState state) => state.damaged.isEmpty
    ? null
    : 'Un fichier de progression était illisible. Je l’ai gardé de côté.';

TokScreen _invitation(ProgressState state, VoidCallback carryOn) => simpleScreen(
  name: 'Progrès',
  header: _header,
  title: ScreenTitle(
    'Tout commence là.',
    phrase:
        _alert(state) ??
        'Grave un premier passage. Tes disques et tes minutes au piano s’afficheront ici.',
  ),
  details: const [
    DrawnDisc(grooves: [null, null, null, null], size: 240),
  ],
  piano: const WalkingPiano(size: 206),
  labels: [KeyLabel(pianoKey: 65, text: 'Jouer un premier passage', main: true, action: carryOn)],
);

TokScreen _progress(
  ProgressState state,
  ProgressViewModel vm,
  Shelving? next,
  VoidCallback carryOn,
) => simpleScreen(
  name: 'Progrès',
  header: _header,
  top: 98,
  title: ScreenTitle(
    '${plural(state.engraved, 'passage')} ${state.engraved > 1 ? 'gravés' : 'gravé'}',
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
                const TokText('Cette semaine', role: TextRole.title),
                TokText('${duration(state.total)} au piano', role: TextRole.note),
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
                const TokText('Tes morceaux', role: TextRole.title),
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
      text: next == null ? 'Choisir un morceau' : _resume(next.card.title),
      main: true,
      action: carryOn,
    ),
  ],
);

/// Un titre trop long pour une étiquette n'y entre pas : il est déjà en tête de la liste.
String _resume(String title) => title.length > 28 ? 'Reprendre ce morceau' : 'Reprendre « $title »';

String _detail(Disc disc) {
  if (disc.engraved == 0) return 'Pas commencé';
  final passages = '${plural(disc.engraved, 'passage')} sur ${disc.passages}';
  return disc.complete
      ? '$passages, en entier'
      : '$passages, meilleure prise ${percent(disc.bestScore!.value)}';
}
