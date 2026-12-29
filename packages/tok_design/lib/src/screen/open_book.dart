import 'dart:math';

import 'package:flutter/widgets.dart';

import '../base/inking.dart';
import '../base/dimensions.dart';
import '../base/tones.dart';

/// Un livre ouvert. Quand [numero] change, une page tourne autour de la reliure.
class OpenBook extends StatefulWidget {
  const OpenBook({super.key, required this.left, required this.right, this.number = 0});

  final Widget left;
  final Widget right;
  final int number;

  static const page = Size(459, 340);

  @override
  State<OpenBook> createState() => _OpenBookState();
}

class _OpenBookState extends State<OpenBook> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, value: 1);
  OpenBook? _old;

  @override
  void didUpdateWidget(OpenBook old) {
    super.didUpdateWidget(old);
    if (old.number == widget.number) return;
    _old = old;
    _turn
      ..duration = durationIn(context, Motions.page)
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Tones.ink,
      borderRadius: BorderRadius.circular(26),
      border: Inking.isInverted(context)
          ? Border.all(color: Tones.paper, width: 3, strokeAlign: BorderSide.strokeAlignOutside)
          : null,
    ),
    child: Inking(
      inverse: false,
      child: AnimatedBuilder(animation: _turn, builder: (_, _) => _pages()),
    ),
  );

  Widget _pages() {
    final newPage = _Page(left: true, child: widget.left);
    final nextPage = _Page(left: false, child: widget.right);
    final old = _old;
    if (old == null || !_turn.isAnimating) return _side(newPage, nextPage);

    final progress = widget.number > old.number;
    final t = Motions.pageCurve.transform(_turn.value);
    final oldPage = _Page(left: true, child: old.left);
    final oldNextPage = _Page(left: false, child: old.right);
    // La page qui tourne montre l'ancien recto, puis le nouveau verso.
    final onRight = progress ? t < 0.5 : t >= 0.5;
    final angle = pi * (t < 0.5 ? t : 1 - t);
    final flying = onRight ? (progress ? oldNextPage : nextPage) : (progress ? newPage : oldPage);
    return Stack(
      children: [
        _side(progress ? oldPage : newPage, progress ? nextPage : oldNextPage),
        Positioned(
          left: onRight ? OpenBook.page.width + 2 : 0,
          child: Transform(
            alignment: onRight ? Alignment.centerLeft : Alignment.centerRight,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0008)
              ..rotateY(onRight ? angle : -angle),
            child: flying,
          ),
        ),
      ],
    );
  }

  Widget _side(Widget left, Widget right) =>
      Row(mainAxisSize: MainAxisSize.min, spacing: 2, children: [left, right]);
}

class _Page extends StatelessWidget {
  const _Page({required this.child, required this.left});

  final Widget child;
  final bool left;

  @override
  Widget build(BuildContext context) {
    final (outside, binding) = (const Radius.circular(17), const Radius.circular(4));
    return Container(
      width: OpenBook.page.width,
      height: OpenBook.page.height,
      padding: left
          ? const EdgeInsets.symmetric(horizontal: 36, vertical: 32)
          : const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Tones.lightPaper,
        borderRadius: BorderRadius.horizontal(
          left: left ? outside : binding,
          right: left ? binding : outside,
        ),
      ),
      child: child,
    );
  }
}
