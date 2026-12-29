import 'dart:math';

import 'package:flutter/widgets.dart';

import '../base/tones.dart';

/// Une boîte par temps de la mesure, remplie par ce qui a été lu.
class BeatBoxes extends StatelessWidget {
  const BeatBoxes({super.key, required this.found, required this.expected});

  final double found;
  final double expected;

  static const _side = 56.0;
  static const _space = 10.0;

  @override
  Widget build(BuildContext context) {
    // Au-delà de huit, elles rétrécissent plutôt que de sortir de la carte.
    final number = max(expected, found).ceil().clamp(1, 24);
    final scale = min(1.0, 8 / number);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size((number * (_side + _space) - _space) * scale, _side * scale),
        painter: _Boxes(found, number, scale),
      ),
    );
  }
}

class _Boxes extends CustomPainter {
  const _Boxes(this.found, this.number, this.scale);

  final double found;
  final int number;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(scale);
    final ink = Paint()..color = Tones.ink;
    final contour = Paint()
      ..color = Tones.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    for (var i = 0; i < number; i++) {
      const steps = BeatBoxes._side + BeatBoxes._space;
      final box = Rect.fromLTWH(i * steps, 0, BeatBoxes._side, BeatBoxes._side);
      final shape = RRect.fromRectAndRadius(box.deflate(2), const Radius.circular(13));
      final part = (found - i).clamp(0.0, 1.0);
      canvas
        ..save()
        ..clipRRect(shape)
        ..drawRect(Rect.fromLTWH(box.left, 0, box.width * part, box.height), ink)
        ..restore()
        ..drawRRect(shape, contour);
    }
  }

  @override
  bool shouldRepaint(_Boxes old) => old.found != found || old.number != number;
}
