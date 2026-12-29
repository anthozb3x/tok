import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';

import '../simple_screen.dart';
import '../texts.dart';
import 'photo_view_model.dart';

/// Lire une partition papier : le module (écran 15), puis les pages (écran 16).
class PhotoView extends ConsumerWidget {
  const PhotoView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(photoProvider);
    final vm = ref.read(photoProvider.notifier);
    return state.installed ? _pages(state, vm) : _module(state, vm);
  }
}

String _megabytes(int octets) => '${(octets / 1e6).round()} Mo';

TokScreen _module(PhotoState state, PhotoViewModel vm) {
  final progress = state.progress;
  final phrase = !vm.published
      ? 'Le module qui lit les photos n’est pas encore publié.\n'
            'En attendant, ajoute un fichier .musicxml, .mxl ou .mid.'
      : state.failure?.message ??
            'Pour lire tes photos, je télécharge un module. Une seule fois.\n'
                'Ensuite tout se passe sur ton PC, sans internet.';
  return simpleScreen(
    name: 'Télécharger le module photo',
    top: 96,
    title: ScreenTitle(
      'Il me faut des lunettes.',
      phrase: progress == null
          ? phrase
          : '${(progress * 100).round()} % de ${_megabytes(vm.size)}. Je range tout à la fin.',
    ),
    details: [Glasses(progress: progress)],
    piano: const WalkingPiano(size: 236),
    labels: [
      KeyLabel(pianoKey: 48, text: progress == null ? 'Plus tard' : 'Annuler', action: vm.later),
      if (vm.published && progress == null)
        KeyLabel(
          pianoKey: 67,
          text: 'Télécharger, ${_megabytes(vm.size)}',
          main: true,
          action: vm.download,
        ),
    ],
    back: vm.later,
  );
}

TokScreen _pages(PhotoState state, PhotoViewModel vm) {
  final redo = state.toRedo;
  final empty = state.pages.isEmpty;
  return simpleScreen(
    name: 'Ranger les pages',
    top: 100,
    title: ScreenTitle(
      empty ? 'Montre-moi ta feuille.' : 'Dans le bon ordre ?',
      phrase: empty
          ? 'Pose-la à plat, sans ombre, et prends chaque page en photo.'
          : redo == null
          ? 'Glisse les pages pour les ranger.'
          : 'Glisse les pages pour les ranger. '
                'La ${redo + 1} est à refaire : '
                '${tiny(state.pages[redo].flaw!.reason)}.',
    ),
    details: [
      if (!empty)
        PageRow(
          pages: [
            for (final (i, p) in state.pages.indexed)
              PhotoPage(title: 'Page ${i + 1}', image: p.path, warning: p.flaw?.short),
          ],
          onMove: vm.move,
          onRemove: vm.remove,
        ),
    ],
    piano: const WalkingPiano(size: 236),
    labels: [
      if (redo != null)
        KeyLabel(pianoKey: 45, text: 'Refaire la page ${redo + 1}', action: () => vm.replace(redo))
      else
        KeyLabel(pianoKey: 45, text: 'Retour', action: vm.later),
      KeyLabel(
        pianoKey: 57,
        text: empty ? 'Choisir une photo' : 'Ajouter une page',
        main: empty,
        action: vm.choose,
      ),
      if (!empty)
        KeyLabel(
          pianoKey: 69,
          text: state.pages.length > 1 ? 'Lire les pages' : 'Lire la page',
          main: true,
          action: vm.read,
        ),
    ],
    back: vm.later,
  );
}
