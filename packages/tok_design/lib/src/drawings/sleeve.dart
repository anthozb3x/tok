import 'package:flutter/widgets.dart';

import '../../../translation.dart';
import '../base/svg_path.dart';
import '../base/shapes.g.dart';
import '../base/dimensions.dart';
import '../base/tones.dart';
import '../controls/actionable.dart';
import 'painted_shape.dart';

enum SleeveShape { sun, round, moon, arpeggio, eye, waltz }

class Sleeve extends StatelessWidget {
  const Sleeve({super.key, required this.shape, this.size = Dimensions.sleeve});

  final SleeveShape shape;
  final double size;

  static final _paths = <SleeveShape, Path>{};

  @override
  Widget build(BuildContext context) {
    final drawing = sleevePaths[shape.name]!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: CustomPaint(
        size: Size.square(size),
        painter: PaintedShape(
          path: _paths[shape] ??= readSvgPath(drawing.path, filling: PathFillType.evenOdd),
          box: const Rect.fromLTWH(0, 0, 190, 190),
          tone: drawing.stroke,
          background: drawing.background,
        ),
      ),
    );
  }
}

/// The black place with a "+", to add a piece.
class AddSleeve extends StatelessWidget {
  const AddSleeve({super.key, required this.action});

  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => ButtonSurface(
    name: tr('Add a piece'),
    action: action,
    radius: 8,
    child: const CustomPaint(size: Size.square(Dimensions.sleeve), painter: _Plus()),
  );
}

class _Plus extends CustomPainter {
  const _Plus();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      Paint()..color = Tones.ink,
    );
    final stroke = Paint()
      ..color = Tones.paper
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(95, 58), const Offset(95, 132), stroke);
    canvas.drawLine(const Offset(58, 95), const Offset(132, 95), stroke);
  }

  @override
  bool shouldRepaint(_Plus old) => false;
}
