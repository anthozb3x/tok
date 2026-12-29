import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' show SoundState, Shelving;

import '../simple_screen.dart';
import '../import/import_view_model.dart';
import '../piece/book_view.dart';
import '../navigation/navigation_view_model.dart';
import '../settings/update_view_model.dart';
import '../services.dart';
import '../texts.dart';
import 'sleeves.dart';
import 'repertoire_state.dart';
import 'repertoire_view_model.dart';

const _header = TokHeader(tab: Tab.repertoire);

class RepertoireView extends ConsumerWidget {
  const RepertoireView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigation = ref.read(navigationProvider.notifier);
    final state = ref.watch(repertoireProvider);
    final vm = ref.read(repertoireProvider.notifier);
    void add() => navigation.go(const ImportLocation());
    // What the user should know, and where to go to learn more.
    final news = ref.watch(importProvider.select((i) => i.news));
    final noSound =
        (ref.watch(soundPreparationProvider).value ?? SoundState.ready) != SoundState.ready;
    final notices = {
      ?news: add,
      if (ref.watch(updateVmProvider.select((m) => m.newVersion != null)))
        tr('A new version is here'): () =>
            navigation.go(const SettingsLocation(SettingsPage.about)),
      if (state.damaged) tr('A file was unreadable'): () => navigation.go(const ProgressLocation()),
      if (noSound)
        tr('No sound. Why?'): () => navigation.go(const SettingsLocation(SettingsPage.sound)),
    };
    final pieces = state.pieces;
    if (pieces == null) return TokScreen(title: tr('Repertoire'), header: _header);
    final current = state.current;
    if (current == null) return _rest(vm, add);
    return switch (state.gesture) {
      Gesture.browse => _crate(state, pieces, current, vm, add, notices),
      Gesture.rename => _rename(state, vm),
      Gesture.delete => _delete(current, vm),
    };
  }
}

TokScreen _crate(
  RepertoireState state,
  List<Shelving> pieces,
  Shelving current,
  RepertoireViewModel vm,
  VoidCallback add,
  Map<String, VoidCallback> notices,
) => TokScreen(
  title: tr('Repertoire'),
  header: _header,
  top: 104,
  corner: [
    TokButton(tr('Add a piece'), style: TokButtonStyle.full, action: add),
    for (final MapEntry(key: text, value: action) in notices.entries)
      TokButton(text, style: TokButtonStyle.light, action: action),
  ],
  content: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      ScreenTitle(tr('Repertoire')),
      const SizedBox(height: 4),
      DiscCrate(
        number: pieces.length,
        chosen: state.chosen,
        onChoice: vm.touch,
        sleeve: (rank) {
          final m = pieces[rank];
          return (title: m.card.title, shape: sleeveOf(m.card.id), grooves: groovesOf(m.disc));
        },
      ),
      const SizedBox(height: 14),
      TokText(current.card.title, role: TextRole.title, size: 40, lines: 1),
      const SizedBox(height: 4),
      TokText(_resume(current), role: TextRole.note),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TokButton(tr('Rename'), action: vm.rename),
          TokButton(tr('Delete'), action: vm.askToDelete),
        ],
      ),
    ],
  ),
  piano: const WalkingPiano(),
  labels: [
    KeyLabel(pianoKey: 47, text: tr('Next'), action: vm.next),
    KeyLabel(pianoKey: 60, text: tr('Open'), main: true, action: vm.open),
  ],
  shortcuts: {
    const SingleActivator(LogicalKeyboardKey.arrowRight): vm.next,
    const SingleActivator(LogicalKeyboardKey.arrowLeft): vm.previous,
  },
);

String _resume(Shelving m) {
  final composer = m.card.composer.isEmpty ? '' : '${m.card.composer}. ';
  final passages = passagesEngraved(m.disc.engraved, m.card.passages);
  return '$composer${m.disc.engraved == 0 ? tr('Not started') : passages}';
}

TokScreen _rest(RepertoireViewModel vm, VoidCallback add) => simpleScreen(
  name: tr('Empty repertoire'),
  title: ScreenTitle(
    tr('Radio silence.'),
    phrase: tr('No pieces yet. Add your own, or start with a classic.'),
  ),
  details: [
    Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 24,
      children: [
        const DashedFrame.empty(),
        const DashedFrame.empty(),
        AddSleeve(action: add),
        const DashedFrame.empty(),
        const DashedFrame.empty(),
      ],
    ),
  ],
  piano: const WalkingPiano(pose: PianoPose.asleep),
  labels: [
    KeyLabel(pianoKey: 50, text: tr('Try the Ode to Joy'), action: vm.tryOde),
    KeyLabel(pianoKey: 67, text: tr('Add a piece'), main: true, action: add),
  ],
);

TokScreen _rename(RepertoireState state, RepertoireViewModel vm) => simpleScreen(
  name: tr('Rename a piece'),
  top: 104,
  title: ScreenTitle(tr('Another name?')),
  details: [
    PieceFields(
      title: state.title,
      composer: state.composer,
      onTitle: vm.writeTitle,
      onComposer: vm.writeComposer,
    ),
  ],
  labels: [
    KeyLabel(pianoKey: 50, text: tr('Cancel'), action: vm.cancel),
    KeyLabel(pianoKey: 67, text: tr('Keep this name'), main: true, action: vm.keepName),
  ],
  back: vm.cancel,
);

TokScreen _delete(Shelving m, RepertoireViewModel vm) => simpleScreen(
  name: tr('Delete a piece'),
  title: ScreenTitle(
    tr('Take it away?'),
    phrase: tr(
      '“{0}” and what you engraved on it will leave Tok.\nThe file you added stays where it is.',
      [m.card.title],
    ),
  ),
  labels: [
    KeyLabel(pianoKey: 50, text: tr('Keep it'), main: true, action: vm.cancel),
    KeyLabel(pianoKey: 67, text: tr('Delete it'), action: vm.delete),
  ],
  back: vm.cancel,
);

/// The title and the composer, to edit.
class PieceFields extends StatelessWidget {
  const PieceFields({
    super.key,
    required this.title,
    required this.composer,
    required this.onTitle,
    required this.onComposer,
  });

  final String title;
  final String composer;
  final ValueChanged<String> onTitle;
  final ValueChanged<String> onComposer;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 14,
    children: [
      TokTextField(caption: tr('Title'), value: title, size: 38, onChange: onTitle),
      TokTextField(caption: tr('Composer'), value: composer, onChange: onComposer),
    ],
  );
}
