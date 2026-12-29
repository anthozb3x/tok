import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:tok_domain/tok_domain.dart';

import '../services.dart';
import 'settings_view_model.dart';

@immutable
class UpdateState {
  const UpdateState({this.newVersion, this.progress, this.message});

  final NewVersion? newVersion;

  /// De 0 à 1 pendant le téléchargement, sinon `null`.
  final double? progress;

  /// Ce qui a raté, à dire à l'utilisateur.
  final String? message;
}

final updateVmProvider = NotifierProvider<UpdateViewModel, UpdateState>(UpdateViewModel.new);

/// Cherche une nouvelle version au lancement. Ne télécharge que si on le demande.
class UpdateViewModel extends Notifier<UpdateState> {
  Download? _download;

  @override
  UpdateState build() {
    // Couper le réglage oublie l'avis, le rallumer cherche tout de suite.
    final allowed = ref.watch(settingsProvider.select((r) => r.checkForUpdates));
    ref.onDispose(() {
      cancel();
      _download = null;
    });
    if (allowed) unawaited(_search());
    return const UpdateState();
  }

  bool get possible => _service != null;
  Updater? get _service => ref.read(updaterProvider);

  Future<void> _search() async {
    final newVersion = await _service?.search();
    if (!ref.mounted || newVersion == null) return;
    if (ref.read(settingsProvider).checkForUpdates) state = UpdateState(newVersion: newVersion);
  }

  Future<void> update() async {
    final newVersion = state.newVersion;
    final service = _service;
    if (newVersion == null || service == null || _download != null) return;
    final t = _download = service.download(newVersion);
    state = UpdateState(newVersion: newVersion, progress: 0);
    final tracking = t.progress.listen((a) {
      if (_download != null) state = UpdateState(newVersion: newVersion, progress: a);
    });
    final failure = await t.end;
    unawaited(tracking.cancel());
    // Le réglage a pu être coupé entre-temps.
    if (!identical(_download, t)) return;
    _download = null;
    if (failure != null) {
      state = UpdateState(
        newVersion: newVersion,
        message: failure == DownloadFailure.cancelled ? null : failure.message,
      );
      return;
    }
    if (await service.install(newVersion) || !ref.mounted) return;
    state = UpdateState(
      newVersion: newVersion,
      message: 'Windows a bloqué l’installation. Recommence, ou passe par la page du projet.',
    );
  }

  void cancel() => _download?.cancel();
}
