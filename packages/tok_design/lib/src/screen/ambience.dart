import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../keyboard/keyboard_geometry.dart';

enum Tab { piece, repertoire, progress, settings }

enum KeyboardStatus {
  connected('Keyboard connected'),
  found('Keyboard found'),
  none('No keyboard');

  const KeyboardStatus(this.text);
  final String text;
}

/// What every screen shares: the player's keyboard and the navigation. The app provides it
/// once, `TokScreen` and `TokHeader` use it.
class Ambience extends InheritedWidget {
  const Ambience({
    super.key,
    this.keyboardStatus = KeyboardStatus.none,
    this.span = KeySpan.complete,
    this.pressed = const _Nobody(),
    this.presses = const Stream.empty(),
    this.onPress,
    this.onRelease,
    this.onGo,
    this.onKeyboard,
    required super.child,
  });

  final KeyboardStatus keyboardStatus;

  /// The keys of the real keyboard.
  final KeySpan span;
  final ValueListenable<Set<int>> pressed;

  /// Every key played, wherever it comes from.
  final Stream<int> presses;
  final ValueChanged<int>? onPress;
  final ValueChanged<int>? onRelease;
  final ValueChanged<Tab>? onGo;
  final VoidCallback? onKeyboard;

  static const _byDefault = Ambience(child: SizedBox());

  static Ambience of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Ambience>() ?? _byDefault;

  @override
  bool updateShouldNotify(Ambience old) =>
      old.keyboardStatus != keyboardStatus ||
      old.span != span ||
      old.pressed != pressed ||
      old.presses != presses;
}

class _Nobody implements ValueListenable<Set<int>> {
  const _Nobody();
  @override
  Set<int> get value => const {};
  @override
  void addListener(VoidCallback _) {}
  @override
  void removeListener(VoidCallback _) {}
}
