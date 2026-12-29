import 'dart:math';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/widgets.dart';

import '../base/inking.dart';
import '../base/dimensions.dart';
import '../drawings/drawn_disc.dart';
import '../drawings/sleeve.dart';
import 'actionable.dart';

typedef ShelvedSleeve = ({String title, SleeveShape shape, List<Groove?> grooves});

/// Les pochettes côte à côte. Le disque de celle qui est choisie dépasse.
/// Seules celles qu'on voit existent : le bac peut en contenir des centaines.
class DiscCrate extends StatefulWidget {
  const DiscCrate({
    super.key,
    required this.number,
    required this.sleeve,
    required this.chosen,
    required this.onChoice,
  });

  final int number;
  final ShelvedSleeve Function(int rank) sleeve;
  final int chosen;

  /// Appelé avec le rang touché, même s'il est déjà choisi.
  final ValueChanged<int> onChoice;

  static const visible = 5;

  @override
  State<DiscCrate> createState() => _DiscCrateState();
}

class _DiscCrateState extends State<DiscCrate> {
  static const _space = 22.0;
  static const _step = Dimensions.sleeve + _space;
  static const _exceeds = 62.0;

  late final _scroll = ScrollController(initialScrollOffset: _target);

  /// La pochette choisie au milieu, sauf aux deux bouts.
  double get _target =>
      (widget.chosen - DiscCrate.visible ~/ 2).clamp(0, max(0, widget.number - DiscCrate.visible)) *
      _step;

  @override
  void didUpdateWidget(DiscCrate old) {
    super.didUpdateWidget(old);
    if (old.chosen == widget.chosen && old.number == widget.number) return;
    if (!_scroll.hasClients) return;
    final duration = durationIn(context, Motions.highlight);
    if (duration == Duration.zero) return _scroll.jumpTo(_target);
    _scroll.animateTo(_target, duration: duration, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: Dimensions.sleeve + _exceeds + 16,
    width: min(widget.number, DiscCrate.visible) * _step - _space + 16,
    child: ScrollConfiguration(
      behavior: const _WithMouse(),
      child: ListView.builder(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemExtent: _step,
        itemCount: widget.number,
        itemBuilder: (_, rank) => Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Row(
              row: widget.sleeve(rank),
              chosen: rank == widget.chosen,
              action: () => widget.onChoice(rank),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.row, required this.chosen, required this.action});

  final ShelvedSleeve row;
  final bool chosen;
  final VoidCallback action;

  @override
  Widget build(BuildContext context) => ButtonSurface(
    name: row.title,
    action: action,
    radius: 8,
    chosen: chosen,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedPositioned(
          duration: durationIn(context, Motions.highlight),
          curve: Motions.highlightCurve,
          left: 5,
          top: chosen ? -60 : 5,
          child: DrawnDisc(grooves: row.grooves, size: 180),
        ),
        Sleeve(shape: row.shape),
      ],
    ),
  );
}

class _WithMouse extends ScrollBehavior {
  const _WithMouse();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) => child;
}
