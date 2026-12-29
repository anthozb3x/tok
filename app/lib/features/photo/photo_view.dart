import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' show DownloadFailure, PhotoFlaw;

import '../simple_screen.dart';
import '../texts.dart';
import 'photo_view_model.dart';

/// Reading a paper score: the module (screen 15), then the pages (screen 16).
class PhotoView extends ConsumerWidget {
  const PhotoView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(photoProvider);
    final vm = ref.read(photoProvider.notifier);
    return state.installed ? _pages(state, vm) : _module(state, vm);
  }
}

String? _failure(DownloadFailure? f) => f == null ? null : tr(f.message);
String? _short(PhotoFlaw? f) => f == null ? null : tr(f.short);

String _megabytes(int octets) => tr('{0} MB', [(octets / 1e6).round()]);

TokScreen _module(PhotoState state, PhotoViewModel vm) {
  final progress = state.progress;
  final phrase = !vm.published
      ? tr(
          'The module that reads photos is not published yet.\nIn the meantime, add a .musicxml, .mxl or .mid file.',
        )
      : _failure(state.failure) ??
            tr(
              'To read your photos, I download a module. Only once.\nThen everything happens on your PC, offline.',
            );
  return simpleScreen(
    name: tr('Download the photo module'),
    top: 96,
    title: ScreenTitle(
      tr('I need glasses.'),
      phrase: progress == null
          ? phrase
          : tr('{0}% of {1}. I’ll tidy everything up at the end.', [
              (progress * 100).round(),
              _megabytes(vm.size),
            ]),
    ),
    details: [Glasses(progress: progress)],
    piano: const WalkingPiano(size: 236),
    labels: [
      KeyLabel(pianoKey: 48, text: progress == null ? tr('Later') : tr('Cancel'), action: vm.later),
      if (vm.published && progress == null)
        KeyLabel(
          pianoKey: 67,
          text: tr('Download, {0}', [_megabytes(vm.size)]),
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
    name: tr('Sort the pages'),
    top: 100,
    title: ScreenTitle(
      empty ? tr('Show me your sheet.') : tr('In the right order?'),
      phrase: empty
          ? tr('Lay it flat, without shadows, and take a photo of each page.')
          : redo == null
          ? tr('Drag the pages to sort them.')
          : tr('Drag the pages to sort them. Page {0} needs another photo: {1}.', [
              redo + 1,
              inSentence(tr(state.pages[redo].flaw!.reason)),
            ]),
    ),
    details: [
      if (!empty)
        PageRow(
          pages: [
            for (final (i, p) in state.pages.indexed)
              PhotoPage(title: tr('Page {0}', [i + 1]), image: p.path, warning: _short(p.flaw)),
          ],
          onMove: vm.move,
          onRemove: vm.remove,
        ),
    ],
    piano: const WalkingPiano(size: 236),
    labels: [
      if (redo != null)
        KeyLabel(
          pianoKey: 45,
          text: tr('Redo page {0}', [redo + 1]),
          action: () => vm.replace(redo),
        )
      else
        KeyLabel(pianoKey: 45, text: tr('Back'), action: vm.later),
      KeyLabel(
        pianoKey: 57,
        text: empty ? tr('Choose a photo') : tr('Add a page'),
        main: empty,
        action: vm.choose,
      ),
      if (!empty)
        KeyLabel(
          pianoKey: 69,
          text: state.pages.length > 1 ? tr('Read the pages') : tr('Read the page'),
          main: true,
          action: vm.read,
        ),
    ],
    back: vm.later,
  );
}
