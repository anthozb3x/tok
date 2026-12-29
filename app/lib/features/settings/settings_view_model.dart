import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_domain/tok_domain.dart';

import '../services.dart';

final settingsProvider = NotifierProvider<SettingsViewModel, Settings>(SettingsViewModel.new);

/// A change applies at once, then is kept.
class SettingsViewModel extends Notifier<Settings> {
  @override
  Settings build() => ref.watch(startSettingsProvider);

  void speak(Language language) => change((s) => s.speaking(language));

  void change(Settings Function(Settings) edit) {
    final before = state;
    state = edit(before);
    ref.read(applySettingsProvider)(before, state);
    unawaited(ref.read(settingsRepositoryProvider).keep(state));
  }
}
