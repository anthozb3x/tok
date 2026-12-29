import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' show FailureReason;

import '../simple_screen.dart';
import '../repertoire/sleeves.dart';
import '../repertoire/repertoire_view.dart';
import 'import_view_model.dart';

/// Adding a piece: from choosing the file to "It's ready."
class ImportView extends ConsumerWidget {
  const ImportView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.read(importProvider.notifier);
    return switch (ref.watch(importProvider)) {
      FileChoice() => _dropped(vm),
      final AlreadyThere e => _alreadyThere(e, vm),
      final ReadingInProgress e => _reading(e, vm),
      final PieceReady e => _ready(e, vm),
      final ImportFailed e => _failed(e, vm),
    };
  }
}

TokScreen _dropped(ImportViewModel vm) => simpleScreen(
  name: tr('Add a piece'),
  top: 108,
  title: ScreenTitle(tr('Drop your piece.')),
  details: [
    DashedFrame(
      radius: 30,
      margin: 18,
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            FormatCard(
              format: FileFormat.sheet,
              title: tr('Sheet music'),
              hint: tr('The safest. Everything is already written.\n.musicxml, .mxl'),
              action: () => vm.choose(ImportViewModel.sheets),
            ),
            FormatCard(
              format: FileFormat.midi,
              title: tr('MIDI file'),
              hint: tr('The notes are right, but there is no sheet music to show.\n.mid'),
              action: () => vm.choose(ImportViewModel.midi),
            ),
            FormatCard(
              format: FileFormat.photo,
              title: tr('Photo'),
              hint: tr('I read the sheet, then you check it with me.\n.jpg, .png'),
              action: vm.resumePhoto,
            ),
          ],
        ),
      ),
    ),
  ],
  piano: const WalkingPiano(size: 236),
  labels: [
    KeyLabel(pianoKey: 48, text: tr('To the repertoire'), action: vm.atRepertoire),
    KeyLabel(pianoKey: 67, text: tr('Choose a file'), main: true, action: vm.choose),
  ],
  back: vm.atRepertoire,
);

TokScreen _alreadyThere(AlreadyThere e, ImportViewModel vm) => simpleScreen(
  name: tr('Piece already added'),
  title: ScreenTitle(
    tr('You already have it.'),
    phrase: tr(
      '“{0}” is in your repertoire. I can put this file in its place.\nYour takes stay if the notes have not changed.',
      [e.card.title],
    ),
  ),
  labels: [
    KeyLabel(pianoKey: 47, text: tr('Cancel'), action: vm.atRepertoire),
    KeyLabel(pianoKey: 57, text: tr('Keep both'), action: vm.keepBoth),
    KeyLabel(pianoKey: 69, text: tr('Replace'), main: true, action: vm.replace),
  ],
  back: vm.atRepertoire,
);

TokScreen _reading(ReadingInProgress e, ImportViewModel vm) => simpleScreen(
  name: tr('Reading in progress'),
  top: 112,
  title: ScreenTitle(
    tr('I’m reading.'),
    size: 120,
    phrase: switch (e.stageProgress) {
      (stage: 'photo', :final done, :final total) => tr(
        'Page {0} of {1}. You can go and get a glass of water.',
        [min(done + 1, total), total],
      ),
      (stage: 'dessin', :final done, :final total) => tr(
        'I’m drawing the sheet music, {0} of {1}. You can go and get a glass of water.',
        [done, total],
      ),
      _ => tr('I’m looking for the notes.'),
    },
  ),
  details: [SheetBeingRead(progress: e.progress, description: tr('Sheet music being read'))],
  piano: null,
  labels: [
    KeyLabel(pianoKey: 52, text: tr('Cancel'), action: vm.cancel),
    KeyLabel(
      pianoKey: 67,
      text: tr('Carry on in the background'),
      main: true,
      action: vm.atRepertoire,
    ),
  ],
);

TokScreen _ready(PieceReady e, ImportViewModel vm) => simpleScreen(
  name: tr('Piece ready'),
  top: 104,
  title: ScreenTitle(tr('It’s ready.'), size: 120),
  details: [
    Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 48,
      children: [
        Sleeve(shape: sleeveOf(e.card.id), size: 300),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 24,
          children: [
            PieceFields(
              title: e.title,
              composer: e.composer,
              onTitle: vm.writeTitle,
              onComposer: vm.writeComposer,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 44,
              children: [
                _count(e.card.measures, 'measure', 'measures'),
                _count(e.card.passages, 'passage', 'passages'),
                _count(e.card.hands, 'hand', 'hands'),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
  labels: [
    KeyLabel(pianoKey: 45, text: tr('Put it in the repertoire'), action: vm.tidy),
    KeyLabel(pianoKey: 53, text: tr('Listen to it all'), action: vm.listenAll),
    // Check first, play next.
    if (e.card.doubts > 0 || e.card.onPaper) ...[
      KeyLabel(pianoKey: 60, text: tr('Play passage 1'), action: vm.play),
      KeyLabel(
        pianoKey: 72,
        text: switch (e.card.doubts) {
          0 => tr('Listen along with the photo'),
          1 => tr('Check the doubt'),
          final n => tr('Check the {0} doubts', [n]),
        },
        main: true,
        action: vm.verify,
      ),
    ] else
      KeyLabel(pianoKey: 67, text: tr('Play passage 1'), main: true, action: vm.play),
  ],
);

Widget _count(int number, String one, String many) => MergeSemantics(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TokText('$number', role: TextRole.figure),
      TokText(trn(number, one, many), role: TextRole.note),
    ],
  ),
);

TokScreen _failed(ImportFailed e, ImportViewModel vm) =>
    e.failure.reason == FailureReason.unreadablePhoto
    ? _unreadablePhoto(e, vm)
    : _failedFile(e, vm);

TokScreen _unreadablePhoto(ImportFailed e, ImportViewModel vm) => simpleScreen(
  name: tr('Unreadable photo'),
  title: ScreenTitle(
    tr('I can’t see a thing.'),
    phrase: tr('{0}\nNothing was added to your repertoire.', [tr(e.failure.message)]),
  ),
  details: const [BlurryPhoto()],
  piano: const WalkingPiano(pose: PianoPose.failed, size: 270),
  labels: [
    KeyLabel(pianoKey: 47, text: tr('To the repertoire'), action: vm.atRepertoire),
    KeyLabel(pianoKey: 57, text: tr('Choose a file'), action: vm.restart),
    KeyLabel(pianoKey: 69, text: tr('Take the photo again'), main: true, action: vm.resumePhoto),
  ],
  back: vm.atRepertoire,
);

TokScreen _failedFile(ImportFailed e, ImportViewModel vm) => simpleScreen(
  name: tr('Import failed'),
  title: ScreenTitle(
    tr('It won’t go through.'),
    phrase: tr('{0}\nNothing was added to your repertoire.', [tr(e.failure.message)]),
  ),
  piano: const WalkingPiano(pose: PianoPose.failed, size: 270),
  labels: [
    KeyLabel(pianoKey: 47, text: tr('To the repertoire'), action: vm.atRepertoire),
    KeyLabel(pianoKey: 69, text: tr('Choose another file'), main: true, action: vm.restart),
  ],
  back: vm.atRepertoire,
);
