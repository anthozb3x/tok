import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_domain/tok_domain.dart';

import '../services.dart';

final settingsProvider = NotifierProvider<SettingsViewModel, Settings>(SettingsViewModel.new);

/// Un changement s'applique tout de suite, puis se garde.
class SettingsViewModel extends Notifier<Settings> {
  @override
  Settings build() => ref.watch(startSettingsProvider);

  void change(Settings Function(Settings) edit) {
    final before = state;
    state = edit(before);
    ref.read(applySettingsProvider)(before, state);
    unawaited(ref.read(settingsRepositoryProvider).keep(state));
  }
}
