import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart';

import '../features/welcome/welcome_view_model.dart';
import '../features/keyboard/keyboard_view_model.dart';
import '../features/navigation/navigation_view_model.dart';
import '../features/settings/settings_view_model.dart';
import '../features/services.dart';

/// The mouse on the drawn keyboard.
typedef KeyboardMouse = ({ValueChanged<int> press, ValueChanged<int> release});

final mouseProvider = Provider<KeyboardMouse>(
  (_) => throw UnimplementedError('souris non fournie'),
);

/// Binds the player's keyboard and the navigation to every screen.
class PlayerAmbience extends ConsumerStatefulWidget {
  const PlayerAmbience({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PlayerAmbience> createState() => _PlayerAmbienceState();
}

class _PlayerAmbienceState extends ConsumerState<PlayerAmbience> {
  final _pressed = ValueNotifier<Set<int>>(const {});
  final _presses = StreamController<int>.broadcast(sync: true);
  late final StreamSubscription<Gesture> _gestures;

  @override
  void initState() {
    super.initState();
    _gestures = ref.read(noteSourceProvider).gestures.listen(_receive);
  }

  @override
  void dispose() {
    unawaited(_gestures.cancel());
    unawaited(_presses.close());
    _pressed.dispose();
    super.dispose();
  }

  void _receive(Gesture gesture) {
    if (gesture is! NotePlayed) return;
    final midi = gesture.pitch.midi;
    _pressed.value = gesture.pressed
        ? {..._pressed.value, midi}
        : ({..._pressed.value}..remove(midi));
    if (gesture.pressed) _presses.add(midi);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final keyboard = ref.watch(keyboardsProvider).active;
    final mouse = ref.watch(mouseProvider);
    final navigation = ref.read(navigationProvider.notifier);
    return Ambience(
      keyboardStatus: keyboard == null ? KeyboardStatus.none : KeyboardStatus.connected,
      span: KeySpan.between(settings.range.low.midi, settings.range.high.midi),
      pressed: _pressed,
      presses: _presses.stream,
      onPress: mouse.press,
      onRelease: mouse.release,
      onGo: (tab) => navigation.openTab(tab.name),
      onKeyboard: () => ref.read(welcomeProvider.notifier).redo(Stage.plugIn),
      child: widget.child,
    );
  }
}
