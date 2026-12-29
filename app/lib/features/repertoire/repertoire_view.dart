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
    // Ce que l'utilisateur doit savoir, et où aller pour en savoir plus.
    final news = ref.watch(importProvider.select((i) => i.news));
    final noSound =
        (ref.watch(soundPreparationProvider).value ?? SoundState.ready) != SoundState.ready;
    final notices = {
      ?news: add,
      if (ref.watch(updateVmProvider.select((m) => m.newVersion != null)))
        'Une nouvelle version est là': () =>
            navigation.go(const SettingsLocation(SettingsPage.about)),
      if (state.damaged)
        'Un fichier était illisible': () => navigation.go(const ProgressLocation()),
      if (noSound)
        'Pas de son. Pourquoi ?': () => navigation.go(const SettingsLocation(SettingsPage.sound)),
    };
    final pieces = state.pieces;
    if (pieces == null) return const TokScreen(title: 'Répertoire', header: _header);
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
  title: 'Répertoire',
  header: _header,
  top: 104,
  corner: [
    TokButton('Ajouter un morceau', style: TokButtonStyle.full, action: add),
    for (final MapEntry(key: text, value: action) in notices.entries)
      TokButton(text, style: TokButtonStyle.light, action: action),
  ],
  content: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const ScreenTitle('Répertoire'),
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
          TokButton('Renommer', action: vm.rename),
          TokButton('Supprimer', action: vm.askToDelete),
        ],
      ),
    ],
  ),
  piano: const WalkingPiano(),
  labels: [
    KeyLabel(pianoKey: 47, text: 'Suivant', action: vm.next),
    KeyLabel(pianoKey: 60, text: 'Ouvrir', main: true, action: vm.open),
  ],
  shortcuts: {
    const SingleActivator(LogicalKeyboardKey.arrowRight): vm.next,
    const SingleActivator(LogicalKeyboardKey.arrowLeft): vm.previous,
  },
);

String _resume(Shelving m) {
  final composer = m.card.composer.isEmpty ? '' : '${m.card.composer}. ';
  final passages = '${plural(m.disc.engraved, 'passage')} sur ${m.card.passages}';
  return '$composer${m.disc.engraved == 0 ? 'Pas commencé' : passages}';
}

TokScreen _rest(RepertoireViewModel vm, VoidCallback add) => simpleScreen(
  name: 'Répertoire vide',
  title: const ScreenTitle(
    'Silence radio.',
    phrase: 'Aucun morceau pour l’instant. Ajoute le tien, ou commence avec un classique.',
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
    KeyLabel(pianoKey: 50, text: 'Essayer l’Ode à la joie', action: vm.tryOde),
    KeyLabel(pianoKey: 67, text: 'Ajouter un morceau', main: true, action: add),
  ],
);

TokScreen _rename(RepertoireState state, RepertoireViewModel vm) => simpleScreen(
  name: 'Renommer un morceau',
  top: 104,
  title: const ScreenTitle('Un autre nom ?'),
  details: [
    PieceFields(
      title: state.title,
      composer: state.composer,
      onTitle: vm.writeTitle,
      onComposer: vm.writeComposer,
    ),
  ],
  labels: [
    KeyLabel(pianoKey: 50, text: 'Annuler', action: vm.cancel),
    KeyLabel(pianoKey: 67, text: 'Garder ce nom', main: true, action: vm.keepName),
  ],
  back: vm.cancel,
);

TokScreen _delete(Shelving m, RepertoireViewModel vm) => simpleScreen(
  name: 'Supprimer un morceau',
  title: ScreenTitle(
    'On l’enlève ?',
    phrase:
        '« ${m.card.title} » et ce que tu as gravé dessus disparaîtront de Tok.\n'
        'Le fichier que tu avais ajouté ne bouge pas.',
  ),
  labels: [
    KeyLabel(pianoKey: 50, text: 'Le garder', main: true, action: vm.cancel),
    KeyLabel(pianoKey: 67, text: 'Le supprimer', action: vm.delete),
  ],
  back: vm.cancel,
);

/// Le titre et le compositeur, à modifier.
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
      TokTextField(caption: 'Titre', value: title, size: 38, onChange: onTitle),
      TokTextField(caption: 'Compositeur', value: composer, onChange: onComposer),
    ],
  );
}
