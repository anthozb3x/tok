import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../base/mesures.dart';

/// Ce que partagent toutes les commandes : clic, clavier, contour de focus et ressort.
class Actionnable extends StatefulWidget {
  const Actionnable({
    super.key,
    required this.enfant,
    this.action,
    this.rayon = 23,
    this.ressort = true,
    this.touches = const {},
  });

  final Widget enfant;
  final VoidCallback? action;
  final double rayon;
  final bool ressort;

  /// Des touches du PC en plus d'Entrée et d'Espace.
  final Map<LogicalKeyboardKey, VoidCallback> touches;

  @override
  State<Actionnable> createState() => _ActionnableState();
}

class _ActionnableState extends State<Actionnable> {
  bool _focus = false;
  bool _survol = false;
  bool _appui = false;

  double get _echelle => !widget.ressort || widget.action == null
      ? 1
      : _appui
      ? 0.96
      : _survol
      ? 1.04
      : 1;

  void _presser(bool appui) => setState(() => _appui = appui);

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    enabled: widget.action != null || widget.touches.isNotEmpty,
    mouseCursor: SystemMouseCursors.click,
    onShowFocusHighlight: (v) => setState(() => _focus = v),
    onShowHoverHighlight: (v) => setState(() => _survol = v),
    shortcuts: {
      for (final touche in widget.touches.keys) SingleActivator(touche): _IntentionTouche(touche),
    },
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.action?.call()),
      _IntentionTouche: CallbackAction<_IntentionTouche>(
        onInvoke: (i) => widget.touches[i.touche]?.call(),
      ),
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.action,
      onTapDown: widget.action == null ? null : (_) => _presser(true),
      onTapUp: widget.action == null ? null : (_) => _presser(false),
      onTapCancel: widget.action == null ? null : () => _presser(false),
      child: AnimatedScale(
        scale: _echelle,
        duration: dureeSelon(context, Mouvements.touche),
        curve: Mouvements.courbeTouche,
        child: ContourDeFocus(visible: _focus, rayon: widget.rayon, enfant: widget.enfant),
      ),
    ),
  );
}

class _IntentionTouche extends Intent {
  const _IntentionTouche(this.touche);
  final LogicalKeyboardKey touche;
}

/// Une surface entière qui fait bouton, comme une carte ou une pochette. [nom] est lu à la place
/// de ce qu'elle contient.
class SurfaceBouton extends StatelessWidget {
  const SurfaceBouton({
    super.key,
    required this.nom,
    required this.action,
    required this.rayon,
    required this.enfant,
    this.choisie,
    this.touches = const {},
  });

  final String nom;
  final VoidCallback? action;
  final double rayon;
  final Widget enfant;

  /// Dans une liste où l'une est choisie.
  final bool? choisie;
  final Map<LogicalKeyboardKey, VoidCallback> touches;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: choisie,
    label: nom,
    excludeSemantics: true,
    onTap: action,
    child: Actionnable(
      action: action,
      rayon: rayon,
      ressort: false,
      touches: touches,
      enfant: enfant,
    ),
  );
}

/// Un trait de 3 px, à 3 px de l'élément.
class ContourDeFocus extends StatelessWidget {
  const ContourDeFocus({
    super.key,
    required this.visible,
    required this.rayon,
    required this.enfant,
  });

  final bool visible;
  final double rayon;
  final Widget enfant;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: visible ? _Contour(Encrage.trait(context), rayon) : null,
    child: enfant,
  );
}

class _Contour extends CustomPainter {
  const _Contour(this.ton, this.rayon);

  final Color ton;
  final double rayon;

  @override
  void paint(Canvas toile, Size taille) => toile.drawRRect(
    RRect.fromRectAndRadius((Offset.zero & taille).inflate(4.5), Radius.circular(rayon + 4.5)),
    Paint()
      ..color = ton
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3,
  );

  @override
  bool shouldRepaint(_Contour ancien) => ancien.ton != ton || ancien.rayon != rayon;
}
