import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../keyboard/keyboard_geometry.dart';

enum Tab { piece, repertoire, progress, settings }

enum KeyboardStatus {
  connected('Clavier connecté'),
  found('Clavier trouvé'),
  none('Aucun clavier');

  const KeyboardStatus(this.text);
  final String text;
}

/// Ce que tous les écrans partagent : le clavier du joueur et la navigation.
/// L'app le fournit une fois, `EcranTok` et `EnteteTok` s'en servent.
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

  /// Les touches du vrai clavier.
  final KeySpan span;
  final ValueListenable<Set<int>> pressed;

  /// Chaque touche jouée, d'où qu'elle vienne.
  final Stream<int> presses;
  final ValueChanged<int>? onPress;
  final ValueChanged<int>? onRelease;
  final ValueChanged<Tab>? onGo;
  final VoidCallback? onKeyboard;

  static const _byDefault = Ambience(child: SizedBox());

  static Ambience de(BuildContext context) =>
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
