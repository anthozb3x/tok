import 'package:flutter/widgets.dart';

/// A shape of the brand, scaled from [box] to the size of the widget.
class PaintedShape extends CustomPainter {
  const PaintedShape({required this.path, required this.box, required this.tone, this.background});

  final Path path;
  final Rect box;
  final Color tone;
  final Color? background;

  @override
  void paint(Canvas canvas, Size size) {
    if (background != null) canvas.drawRect(Offset.zero & size, Paint()..color = background!);
    canvas.scale(size.width / box.width);
    canvas.translate(-box.left, -box.top);
    canvas.drawPath(path, Paint()..color = tone);
  }

  @override
  bool shouldRepaint(PaintedShape old) =>
      old.path != path || old.tone != tone || old.background != background;
}
