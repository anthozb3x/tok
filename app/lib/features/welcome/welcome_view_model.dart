import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:tok_domain/tok_domain.dart';

import '../navigation/navigation_view_model.dart';
import '../settings/settings_view_model.dart';
import '../services.dart';

enum Stage { welcome, plugIn, low, high }

@immutable
class WelcomeState {
  const WelcomeState(this.stage, {this.low, this.tooShort = false});
  final Stage stage;

  /// The lowest key, once played.
  final Pitch? low;

  /// The last key played cannot be the highest one.
  final bool tooShort;
}

final welcomeProvider = NotifierProvider<WelcomeViewModel, WelcomeState>(WelcomeViewModel.new);

/// Welcome, plug in the keyboard, set it up. Every stage can be skipped.
class WelcomeViewModel extends Notifier<WelcomeState> {
  Duration _since = Duration.zero;

  @override
  WelcomeState build() {
    final subscription = ref.read(noteSourceProvider).gestures.listen(_receive);
    ref.onDispose(subscription.cancel);
    return const WelcomeState(Stage.welcome);
  }

  NavigationViewModel get _navigation => ref.read(navigationProvider.notifier);

  void begin() => _moveTo(Stage.plugIn);
  void adjust() => _moveTo(Stage.low);

  /// Go back to a stage from the settings or the header.
  void redo(Stage stage) {
    _moveTo(stage);
    _navigation.go(const WelcomeLocation());
  }

  void _moveTo(Stage stage) {
    _since = ref.read(clockProvider).now;
    state = WelcomeState(stage);
  }

  void _receive(Gesture gesture) {
    // The key that opened this stage does not answer it.
    if (gesture is! NotePlayed || !gesture.pressed || gesture.time <= _since) return;
    switch (state) {
      case WelcomeState(stage: Stage.low):
        _since = gesture.time;
        state = WelcomeState(Stage.high, low: gesture.pitch);
      case WelcomeState(stage: Stage.high, :final low?):
        if (gesture.pitch.midi - low.midi < KeyboardRange.minimum) {
          state = WelcomeState(Stage.high, low: low, tooShort: true);
        } else {
          complete(range: KeyboardRange(low, gesture.pitch));
        }
      case _:
    }
  }

  /// Keeps the range if it is known, and goes back where we came from.
  void complete({KeyboardRange? range}) {
    final firstTime = !ref.read(settingsProvider).welcomeSeen;
    ref.read(settingsProvider.notifier).change((r) => r.copy(range: range, welcomeSeen: true));
    state = const WelcomeState(Stage.welcome);
    _navigation.go(firstTime ? const RepertoireLocation() : const SettingsLocation());
  }
}
