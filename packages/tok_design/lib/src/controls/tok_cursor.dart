import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../base/tones.dart';
import 'actionable.dart';

/// Un curseur de 0 à 1. Les flèches avancent d'un pas de 0,05.
class TokCursor extends StatelessWidget {
  const TokCursor({super.key, required this.name, required this.value, this.onChange});

  static const _width = 300.0;
  static const _button = 34.0;

  final String name;
  final double value;
  final ValueChanged<double>? onChange;

  void _adjust(double v) => onChange?.call(v.clamp(0, 1).toDouble());
  void _slide(Offset point) => _adjust((point.dx - _button / 2) / (_width - _button));

  @override
  Widget build(BuildContext context) {
    void plus() => _adjust(value + 0.05);
    void less() => _adjust(value - 0.05);
    String percent(double v) => '${(v.clamp(0, 1) * 100).round()} %';
    return Semantics(
      slider: true,
      label: name,
      value: percent(value),
      increasedValue: percent(value + 0.05),
      decreasedValue: percent(value - 0.05),
      onIncrease: plus,
      onDecrease: less,
      child: Actionable(
        radius: 14,
        spring: false,
        keys: {
          LogicalKeyboardKey.arrowRight: plus,
          LogicalKeyboardKey.arrowUp: plus,
          LogicalKeyboardKey.arrowLeft: less,
          LogicalKeyboardKey.arrowDown: less,
        },
        child: GestureDetector(
          onTapDown: (d) => _slide(d.localPosition),
          onHorizontalDragUpdate: (d) => _slide(d.localPosition),
          child: CustomPaint(
            size: const Size(_width, _button),
            painter: _Cursor(value.clamp(0, 1).toDouble()),
          ),
        ),
      ),
    );
  }
}

class _Cursor extends CustomPainter {
  const _Cursor(this.value);

  final double value;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = Tones.ink;
    final middle = size.height / 2;
    canvas.drawRRect(
      RRect.fromLTRBR(0, middle - 4, size.width, middle + 4, const Radius.circular(4)),
      ink,
    );
    final center = Offset(middle + value * (size.width - size.height), middle);
    canvas.drawCircle(center, middle, ink);
    canvas.drawCircle(center, middle - 3, Paint()..color = Tones.lightPaper);
    canvas.drawCircle(center, middle - 8, ink);
  }

  @override
  bool shouldRepaint(_Cursor old) => old.value != value;
}
