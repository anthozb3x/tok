import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../translation.dart';
import '../drawings/photo_page.dart';
import 'actionable.dart';
import 'tok_button.dart';

/// Pages to sort: drag them with the mouse, or move them with the arrows.
class PageRow extends StatelessWidget {
  const PageRow({super.key, required this.pages, required this.onMove, required this.onRemove});

  final List<PhotoPage> pages;
  final void Function(int from, int to) onMove;
  final ValueChanged<int> onRemove;

  /// Beyond that, the row scrolls.
  static const _visible = 5;
  static const _case = 218.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 340,
    width: (pages.length > _visible ? _visible + 0.5 : pages.length) * _case,
    child: ListView.builder(
      scrollDirection: Axis.horizontal,
      itemExtent: _case,
      itemCount: pages.length,
      itemBuilder: (_, rank) => DragTarget<int>(
        onAcceptWithDetails: (d) => onMove(d.data, rank),
        builder: (context, hovers, _) => AnimatedPadding(
          duration: const Duration(milliseconds: 120),
          padding: EdgeInsets.only(top: hovers.isEmpty ? 8 : 0),
          child: Column(
            children: [
              Draggable<int>(
                data: rank,
                feedback: Opacity(opacity: 0.85, child: pages[rank]),
                childWhenDragging: Opacity(opacity: 0.3, child: pages[rank]),
                child: ButtonSurface(
                  name: tr('{0}. The arrows move it.', [pages[rank].title]),
                  radius: 12,
                  action: () {},
                  keys: {
                    LogicalKeyboardKey.arrowLeft: () => onMove(rank, rank - 1),
                    LogicalKeyboardKey.arrowRight: () => onMove(rank, rank + 1),
                  },
                  child: pages[rank],
                ),
              ),
              TokButton(tr('Remove'), action: () => onRemove(rank)),
            ],
          ),
        ),
      ),
    ),
  );
}
