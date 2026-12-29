import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:tok_design/translation.dart';
import 'package:tok_domain/tok_domain.dart';

import '../import/import_view_model.dart';
import '../navigation/navigation_view_model.dart';
import '../services.dart';

/// A page to read, and what is wrong with it.
@immutable
class PageToRead {
  const PageToRead(this.path, this.flaw);
  final String path;
  final PhotoFlaw? flaw;
}

@immutable
class PhotoState {
  const PhotoState({this.pages = const [], this.installed = false, this.progress, this.failure});

  final List<PageToRead> pages;

  /// The photo module is there.
  final bool installed;

  /// The download of the module, from 0 to 1, or `null` if it has not started.
  final double? progress;
  final DownloadFailure? failure;

  /// The rank of the first page to redo.
  int? get toRedo {
    final rank = pages.indexWhere((p) => p.flaw != null);
    return rank < 0 ? null : rank;
  }

  PhotoState copy({List<PageToRead>? pages, bool? installed}) =>
      PhotoState(pages: pages ?? this.pages, installed: installed ?? this.installed);
}

final photoProvider = NotifierProvider<PhotoViewModel, PhotoState>(PhotoViewModel.new);

/// The photo module, then the pages: add, sort, replace and read them.
class PhotoViewModel extends Notifier<PhotoState> {
  static const extensions = ['jpg', 'jpeg', 'png'];

  Download? _download;

  @override
  PhotoState build() => PhotoState(installed: _module.installed);

  PhotoModule get _module => ref.read(photoModuleProvider);
  int get size => _module.size;
  bool get published => _module.published;

  void open() {
    state = state.copy(installed: _module.installed);
    ref.read(navigationProvider.notifier).go(const PhotoLocation());
  }

  Future<void> download() async {
    if (_download != null || !published) return;
    final t = _download = _module.download();
    state = PhotoState(pages: state.pages, progress: 0);
    final tracking = t.progress.listen((a) => state = PhotoState(pages: state.pages, progress: a));
    final failure = await t.end;
    unawaited(tracking.cancel());
    _download = null;
    if (!ref.mounted) return;
    state = PhotoState(
      pages: state.pages,
      installed: failure == null,
      failure: failure == DownloadFailure.cancelled ? null : failure,
    );
  }

  void later() {
    _download?.cancel();
    ref.read(navigationProvider.notifier).go(const ImportLocation());
  }

  Future<void> choose() async {
    final photo = await _ask();
    if (photo != null) await add([photo]);
  }

  Future<String?> _ask() =>
      ref.read(pickerProvider).choose(what: tr('Photos'), extensions: extensions);

  Future<void> add(List<String> photos) async {
    for (final photo in photos) {
      final page = await _examine(photo);
      state = state.copy(pages: [...state.pages, page]);
    }
  }

  Future<PageToRead> _examine(String photo) async {
    final examination = await ref.read(examinerProvider).examine(photo);
    return PageToRead(photo, examination == null ? PhotoFlaw.damaged : examination.flaw);
  }

  Future<void> replace(int rank) async {
    final photo = await _ask();
    if (photo == null || rank >= state.pages.length) return;
    final page = await _examine(photo);
    state = state.copy(pages: [...state.pages]..[rank] = page);
  }

  void move(int from, int to) {
    final pages = [...state.pages];
    if (from < 0 || from >= pages.length || to < 0 || to >= pages.length) return;
    pages.insert(to, pages.removeAt(from));
    state = state.copy(pages: pages);
  }

  void remove(int rank) => state = state.copy(pages: [...state.pages]..removeAt(rank));

  Future<void> read() async {
    if (state.pages.isEmpty) return;
    final photos = [for (final p in state.pages) p.path];
    await ref.read(importProvider.notifier).readPhotos(photos);
    // The pages stay if reading failed: one can be changed and tried again.
    if (ref.read(importProvider) is PieceReady) state = state.copy(pages: const []);
  }
}
