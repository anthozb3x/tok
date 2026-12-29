import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/translation.dart';
import 'package:tok_domain/tok_domain.dart';

import '../review/review_view_model.dart';
import '../navigation/navigation_view_model.dart';
import '../photo/photo_view_model.dart';
import '../piece/piece_view_model.dart';
import '../repertoire/repertoire_view_model.dart';
import '../services.dart';
import 'import_state.dart';

export 'import_state.dart';

final importProvider = NotifierProvider<ImportViewModel, ImportState>(ImportViewModel.new);

class ImportViewModel extends Notifier<ImportState> {
  static const sheets = ['musicxml', 'xml', 'mxl'];
  static const midi = ['mid', 'midi'];

  Job? _job;

  @override
  ImportState build() => const FileChoice();

  NavigationViewModel get _navigation => ref.read(navigationProvider.notifier);
  RepertoireViewModel get _repertoire => ref.read(repertoireProvider.notifier);

  Future<void> choose([List<String> extensions = const [...sheets, ...midi]]) async {
    final file = await ref
        .read(pickerProvider)
        .choose(what: tr('Sheet music and MIDI'), extensions: extensions);
    if (file != null) await propose(file);
  }

  /// What was dropped on the window: a piece, or photos of its pages.
  Future<void> drop(List<String> files) async {
    final photos = [
      for (final f in files)
        if (PhotoViewModel.extensions.contains(_extension(f))) f,
    ];
    if (photos.isEmpty) return propose(files.first);
    final photo = ref.read(photoProvider.notifier)..open();
    await photo.add(photos);
  }

  Future<void> readPhotos(List<String> photos) async {
    if (_job != null) return;
    _navigation.go(const ImportLocation());
    final reader = ref.read(photoModuleProvider).command;
    await _follow(ref.read(pieceRepositoryProvider).addPhotos(photos, reader: reader));
  }

  static String _extension(String file) => file.split('.').last.toLowerCase();

  /// A file chosen or dropped on the window. One import at a time.
  Future<void> propose(String file) async {
    if (_job != null) return;
    _navigation.go(const ImportLocation());
    if (![...sheets, ...midi].contains(_extension(file))) {
      state = const ImportFailed(ImportFailure(FailureReason.unknownFormat));
      return;
    }
    final already = await ref.read(addPieceProvider).alreadyThere(file);
    if (already != null) {
      state = AlreadyThere(file, already);
    } else {
      await _follow(ref.read(addPieceProvider)(file));
    }
  }

  Future<void> replace() async {
    if (state case AlreadyThere(:final file, :final card)) {
      state = const ReadingInProgress();
      await _follow(await ref.read(addPieceProvider).replace(file, card.id));
    }
  }

  Future<void> keepBoth() async {
    if (state case AlreadyThere(:final file)) {
      await _follow(ref.read(addPieceProvider)(file));
    }
  }

  Future<void> _follow(ImportRunning running) async {
    _job = running.job;
    state = const ReadingInProgress();
    final tracking = running.job.stageProgress.listen(
      (a) => state = ReadingInProgress(stageProgress: a),
    );
    final result = await running.result;
    unawaited(tracking.cancel());
    _job = null;
    if (!ref.mounted) return;
    switch (result) {
      case PieceAdded(:final card):
        await _repertoire.refresh(choose: card.id);
        state = PieceReady(card, title: card.title, composer: card.composer);
      case AdditionFailed(:final failure):
        state = failure.reason == FailureReason.cancelled
            ? const FileChoice()
            : ImportFailed(failure);
    }
  }

  void cancel() {
    _job?.cancel();
    if (_job == null) restart();
  }

  void restart() => state = const FileChoice();

  void atRepertoire() {
    if (_job == null) restart();
    _navigation.go(const RepertoireLocation());
  }

  void writeTitle(String title) => _write((p) => p.copy(title: title));
  void writeComposer(String name) => _write((p) => p.copy(composer: name));

  void _write(PieceReady Function(PieceReady) edit) {
    if (state case final PieceReady ready) state = edit(ready);
  }

  Future<void> tidy() async {
    await _keepNames();
    atRepertoire();
  }

  Future<void> play() => _open();

  /// The whole piece, from its first note.
  Future<void> listenAll() async {
    if (await _open()) ref.read(pieceProvider.notifier).listenStraight();
  }

  /// Opens the piece that is ready, at its first passage.
  Future<bool> _open() async {
    if (state case PieceReady(:final card)) {
      await _keepNames();
      restart();
      await _repertoire.openIndex(card.id, passage: 1);
      return true;
    }
    return false;
  }

  /// A doubtful piece is checked before it is played. Read from paper, it is then listened to
  /// along with the photo.
  Future<void> verify() async {
    if (state case PieceReady(:final card)) {
      await _keepNames();
      restart();
      await ref.read(reviewProvider.notifier).open(card.id);
    }
  }

  void resumePhoto() {
    restart();
    ref.read(photoProvider.notifier).open();
  }

  Future<void> _keepNames() async {
    if (state case PieceReady(:final card, :final title, :final composer)) {
      if (title == card.title && composer == card.composer) return;
      await ref.read(renamePieceProvider)(card, title: title, composer: composer);
      await _repertoire.refresh(choose: card.id);
    }
  }
}
