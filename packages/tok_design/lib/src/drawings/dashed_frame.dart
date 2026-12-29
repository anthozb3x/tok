import 'package:flutter/widgets.dart';

import '../base/tones.dart';

/// Un contour en tirets : une place à remplir.
class DashedFrame extends StatelessWidget {
  const DashedFrame({
    super.key,
    required this.child,
    this.radius = 8,
    this.tone = Tones.ink,
    this.margin = 14,
  });

  /// Une place vide de la taille d'une pochette.
  const DashedFrame.empty({super.key, double size = 190})
    : child = const SizedBox.shrink(),
      radius = 8,
      tone = Tones.darkPaper,
      margin = size / 2;

  final Widget child;
  final double radius;
  final Color tone;
  final double margin;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _Dashes(tone, radius),
    child: Padding(padding: EdgeInsets.all(margin), child: child),
  );
}

class _Dashes extends CustomPainter {
  const _Dashes(this.tone, this.radius);

  final Color tone;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final contour = Path()
      ..addRRect(RRect.fromRectAndRadius((Offset.zero & size).deflate(2), Radius.circular(radius)));
    final stroke = Paint()
      ..color = tone
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    for (final line in contour.computeMetrics()) {
      for (var d = 0.0; d < line.length; d += 14) {
        canvas.drawPath(line.extractPath(d, d + 8), stroke);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashes old) => old.tone != tone || old.radius != radius;
}
