import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../base/inking.dart';
import '../base/dimensions.dart';

/// Ce que partagent toutes les commandes : clic, clavier, contour de focus et ressort.
class Actionable extends StatefulWidget {
  const Actionable({
    super.key,
    required this.child,
    this.action,
    this.radius = 23,
    this.spring = true,
    this.keys = const {},
  });

  final Widget child;
  final VoidCallback? action;
  final double radius;
  final bool spring;

  /// Des touches du PC en plus d'Entrée et d'Espace.
  final Map<LogicalKeyboardKey, VoidCallback> keys;

  @override
  State<Actionable> createState() => _ActionableState();
}

class _ActionableState extends State<Actionable> {
  bool _focus = false;
  bool _hover = false;
  bool _pressed = false;

  double get _scale => !widget.spring || widget.action == null
      ? 1
      : _pressed
      ? 0.96
      : _hover
      ? 1.04
      : 1;

  void _setPressed(bool press) => setState(() => _pressed = press);

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    enabled: widget.action != null || widget.keys.isNotEmpty,
    mouseCursor: SystemMouseCursors.click,
    onShowFocusHighlight: (v) => setState(() => _focus = v),
    onShowHoverHighlight: (v) => setState(() => _hover = v),
    shortcuts: {
      for (final pianoKey in widget.keys.keys) SingleActivator(pianoKey): _KeyIntent(pianoKey),
    },
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.action?.call()),
      _KeyIntent: CallbackAction<_KeyIntent>(onInvoke: (i) => widget.keys[i.pianoKey]?.call()),
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.action,
      onTapDown: widget.action == null ? null : (_) => _setPressed(true),
      onTapUp: widget.action == null ? null : (_) => _setPressed(false),
      onTapCancel: widget.action == null ? null : () => _setPressed(false),
      child: AnimatedScale(
        scale: _scale,
        duration: durationIn(context, Motions.pianoKey),
        curve: Motions.keyCurve,
        child: FocusContour(visible: _focus, radius: widget.radius, child: widget.child),
      ),
    ),
  );
}

class _KeyIntent extends Intent {
  const _KeyIntent(this.pianoKey);
  final LogicalKeyboardKey pianoKey;
}

/// Une surface entière qui fait bouton, comme une carte ou une pochette. [nom] est lu à la place
/// de ce qu'elle contient.
class ButtonSurface extends StatelessWidget {
  const ButtonSurface({
    super.key,
    required this.name,
    required this.action,
    required this.radius,
    required this.child,
    this.chosen,
    this.keys = const {},
  });

  final String name;
  final VoidCallback? action;
  final double radius;
  final Widget child;

  /// Dans une liste où l'une est choisie.
  final bool? chosen;
  final Map<LogicalKeyboardKey, VoidCallback> keys;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: chosen,
    label: name,
    excludeSemantics: true,
    onTap: action,
    child: Actionable(action: action, radius: radius, spring: false, keys: keys, child: child),
  );
}

/// Un trait de 3 px, à 3 px de l'élément.
class FocusContour extends StatelessWidget {
  const FocusContour({super.key, required this.visible, required this.radius, required this.child});

  final bool visible;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: visible ? _Contour(Inking.stroke(context), radius) : null,
    child: child,
  );
}

class _Contour extends CustomPainter {
  const _Contour(this.tone, this.radius);

  final Color tone;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    RRect.fromRectAndRadius((Offset.zero & size).inflate(4.5), Radius.circular(radius + 4.5)),
    Paint()
      ..color = tone
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3,
  );

  @override
  bool shouldRepaint(_Contour old) => old.tone != tone || old.radius != radius;
}
