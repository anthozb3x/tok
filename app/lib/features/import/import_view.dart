import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' show FailureReason;

import '../simple_screen.dart';
import '../repertoire/sleeves.dart';
import '../repertoire/repertoire_view.dart';
import 'import_view_model.dart';

/// Ajouter un morceau : du choix du fichier à « C'est prêt. »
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
  name: 'Ajouter un morceau',
  top: 108,
  title: const ScreenTitle('Dépose ton morceau.'),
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
              title: 'Partition',
              hint: 'Le plus sûr. Tout est déjà écrit.\n.musicxml, .mxl',
              action: () => vm.choose(ImportViewModel.sheets),
            ),
            FormatCard(
              format: FileFormat.midi,
              title: 'Fichier MIDI',
              hint: 'Les notes sont bonnes, mais il n’y a pas de partition à afficher.\n.mid',
              action: () => vm.choose(ImportViewModel.midi),
            ),
            FormatCard(
              format: FileFormat.photo,
              title: 'Photo',
              hint: 'Je lis la feuille, puis tu vérifies avec moi.\n.jpg, .png',
              action: vm.resumePhoto,
            ),
          ],
        ),
      ),
    ),
  ],
  piano: const WalkingPiano(size: 236),
  labels: [
    KeyLabel(pianoKey: 48, text: 'Au répertoire', action: vm.atRepertoire),
    KeyLabel(pianoKey: 67, text: 'Choisir un fichier', main: true, action: vm.choose),
  ],
  back: vm.atRepertoire,
);

TokScreen _alreadyThere(AlreadyThere e, ImportViewModel vm) => simpleScreen(
  name: 'Morceau déjà ajouté',
  title: ScreenTitle(
    'Tu l’as déjà.',
    phrase:
        '« ${e.card.title} » est dans ton répertoire. Je peux mettre ce fichier à la place.\n'
        'Tes prises restent si les notes n’ont pas changé.',
  ),
  labels: [
    KeyLabel(pianoKey: 47, text: 'Annuler', action: vm.atRepertoire),
    KeyLabel(pianoKey: 57, text: 'Garder les deux', action: vm.keepBoth),
    KeyLabel(pianoKey: 69, text: 'Remplacer', main: true, action: vm.replace),
  ],
  back: vm.atRepertoire,
);

TokScreen _reading(ReadingInProgress e, ImportViewModel vm) => simpleScreen(
  name: 'Lecture en cours',
  top: 112,
  title: ScreenTitle(
    'Je lis.',
    size: 120,
    phrase: switch (e.stageProgress) {
      (stage: 'photo', :final done, :final total) =>
        'Page ${min(done + 1, total)} sur $total. Tu peux aller boire un verre d’eau.',
      (stage: 'dessin', :final done, :final total) =>
        'Je dessine la partition, $done sur $total. Tu peux aller boire un verre d’eau.',
      _ => 'Je cherche les notes.',
    },
  ),
  details: [SheetBeingRead(progress: e.progress, description: 'Partition en cours de lecture')],
  piano: null,
  labels: [
    KeyLabel(pianoKey: 52, text: 'Annuler', action: vm.cancel),
    KeyLabel(pianoKey: 67, text: 'Continuer en fond', main: true, action: vm.atRepertoire),
  ],
);

TokScreen _ready(PieceReady e, ImportViewModel vm) => simpleScreen(
  name: 'Morceau prêt',
  top: 104,
  title: const ScreenTitle('C’est prêt.', size: 120),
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
                _count(e.card.measures, 'mesure'),
                _count(e.card.passages, 'passage'),
                _count(e.card.hands, 'main'),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
  labels: [
    KeyLabel(pianoKey: 50, text: 'Ranger au répertoire', action: vm.tidy),
    // D'abord vérifier, ensuite jouer.
    if (e.card.doubts > 0 || e.card.onPaper) ...[
      KeyLabel(pianoKey: 60, text: 'Jouer le passage 1', action: vm.play),
      KeyLabel(
        pianoKey: 71,
        text: switch (e.card.doubts) {
          0 => 'Écouter en suivant la photo',
          1 => 'Vérifier le doute',
          final n => 'Vérifier les $n doutes',
        },
        main: true,
        action: vm.verify,
      ),
    ] else
      KeyLabel(pianoKey: 67, text: 'Jouer le passage 1', main: true, action: vm.play),
  ],
);

Widget _count(int number, String word) => MergeSemantics(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TokText('$number', role: TextRole.figure),
      TokText(number > 1 ? '${word}s' : word, role: TextRole.note),
    ],
  ),
);

TokScreen _failed(ImportFailed e, ImportViewModel vm) =>
    e.failure.reason == FailureReason.unreadablePhoto
    ? _unreadablePhoto(e, vm)
    : _failedFile(e, vm);

TokScreen _unreadablePhoto(ImportFailed e, ImportViewModel vm) => simpleScreen(
  name: 'Photo illisible',
  title: ScreenTitle(
    'Là, je ne vois rien.',
    phrase: '${e.failure.message}\nRien n’a été ajouté à ton répertoire.',
  ),
  details: const [BlurryPhoto()],
  piano: const WalkingPiano(pose: PianoPose.failed, size: 270),
  labels: [
    KeyLabel(pianoKey: 47, text: 'Au répertoire', action: vm.atRepertoire),
    KeyLabel(pianoKey: 57, text: 'Choisir un fichier', action: vm.restart),
    KeyLabel(pianoKey: 69, text: 'Reprendre la photo', main: true, action: vm.resumePhoto),
  ],
  back: vm.atRepertoire,
);

TokScreen _failedFile(ImportFailed e, ImportViewModel vm) => simpleScreen(
  name: 'Import raté',
  title: ScreenTitle(
    'Ça ne passe pas.',
    phrase: '${e.failure.message}\nRien n’a été ajouté à ton répertoire.',
  ),
  piano: const WalkingPiano(pose: PianoPose.failed, size: 270),
  labels: [
    KeyLabel(pianoKey: 47, text: 'Au répertoire', action: vm.atRepertoire),
    KeyLabel(pianoKey: 69, text: 'Choisir un autre fichier', main: true, action: vm.restart),
  ],
  back: vm.atRepertoire,
);
