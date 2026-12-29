import 'dart:math';

import 'package:flutter/widgets.dart';

import '../base/inking.dart';
import '../controls/tok_button.dart';
import 'keyboard_geometry.dart';

/// Une action posée sur une touche : la jouer ou cliquer fait la même chose.
class KeyLabel extends StatelessWidget {
  const KeyLabel({
    super.key,
    required this.pianoKey,
    required this.text,
    required this.action,
    this.main = false,
  });

  final int pianoKey;
  final String text;
  final bool main;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) =>
      TokButton(text, style: main ? TokButtonStyle.full : TokButtonStyle.simple, action: action);
}

/// Pose les étiquettes au-dessus de leur touche, sans qu'elles se chevauchent.
class LabelRow extends StatelessWidget {
  const LabelRow({super.key, required this.labels, required this.span});

  final List<KeyLabel> labels;
  final KeySpan span;

  @override
  Widget build(BuildContext context) {
    final keys = span.place([for (final e in labels) e.pianoKey]);
    final stroke = Inking.stroke(context);
    return CustomMultiChildLayout(
      delegate: _Placement(keys, span),
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          LayoutId(id: i, child: labels[i]),
          LayoutId(
            id: 'trait $i',
            child: DecoratedBox(
              decoration: BoxDecoration(color: stroke, borderRadius: BorderRadius.circular(2)),
            ),
          ),
        ],
      ],
    );
  }
}

class _Placement extends MultiChildLayoutDelegate {
  _Placement(this.keys, this.span);

  static const _edge = 8.0;
  static const _space = 6.0;
  static const _stroke = Size(4, 24);

  final List<int> keys;
  final KeySpan span;

  @override
  void performLayout(Size size) {
    final geometry = KeyboardGeometry.de(span, size.width);
    final widths = <double>[];
    final lefts = <double>[];
    var end = _edge;
    for (var i = 0; i < keys.length; i++) {
      final box = layoutChild(i, BoxConstraints.loose(size));
      widths.add(box.width);
      lefts.add(max(end, geometry.center(keys[i]) - box.width / 2));
      end = lefts[i] + box.width + _space;
    }
    // Ce qui dépasse à droite repousse les étiquettes vers la gauche.
    var limit = size.width - _edge;
    for (var i = keys.length - 1; i >= 0; i--) {
      lefts[i] = min(lefts[i], limit - widths[i]);
      limit = lefts[i] - _space;
    }
    final lineTop = size.height - _stroke.height - 4;
    for (var i = 0; i < keys.length; i++) {
      positionChild(i, Offset(lefts[i], 0));
      layoutChild('trait $i', BoxConstraints.tight(_stroke));
      positionChild('trait $i', Offset(geometry.center(keys[i]) - 2, lineTop));
    }
  }

  @override
  bool shouldRelayout(_Placement old) => true;
}
