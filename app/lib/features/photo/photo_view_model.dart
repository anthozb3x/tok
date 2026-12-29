import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:tok_domain/tok_domain.dart';

import '../import/import_view_model.dart';
import '../navigation/navigation_view_model.dart';
import '../services.dart';

/// Une page à lire, et ce qui ne va pas dessus.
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

  /// Le module photo est là.
  final bool installed;

  /// Le téléchargement du module, de 0 à 1, ou `null` s'il n'a pas commencé.
  final double? progress;
  final DownloadFailure? failure;

  /// Le rang de la première page à refaire.
  int? get toRedo {
    final rank = pages.indexWhere((p) => p.flaw != null);
    return rank < 0 ? null : rank;
  }

  PhotoState copy({List<PageToRead>? pages, bool? installed}) =>
      PhotoState(pages: pages ?? this.pages, installed: installed ?? this.installed);
}

final photoProvider = NotifierProvider<PhotoViewModel, PhotoState>(PhotoViewModel.new);

/// Le module photo, puis les pages : les ajouter, les ranger, les remplacer et les lire.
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

  Future<String?> _ask() => ref.read(pickerProvider).choose(what: 'Photos', extensions: extensions);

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

  void move(int de, int to) {
    final pages = [...state.pages];
    if (de < 0 || de >= pages.length || to < 0 || to >= pages.length) return;
    pages.insert(to, pages.removeAt(de));
    state = state.copy(pages: pages);
  }

  void remove(int rank) => state = state.copy(pages: [...state.pages]..removeAt(rank));

  Future<void> read() async {
    if (state.pages.isEmpty) return;
    final photos = [for (final p in state.pages) p.path];
    await ref.read(importProvider.notifier).readPhotos(photos);
    // Les pages restent si la lecture a raté : on peut en changer une et recommencer.
    if (ref.read(importProvider) is PieceReady) state = state.copy(pages: const []);
  }
}
