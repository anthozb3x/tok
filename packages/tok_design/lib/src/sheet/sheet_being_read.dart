import 'package:flutter/widgets.dart';

import '../base/svg_path.dart';
import '../base/inking.dart';
import '../base/shapes.g.dart';
import '../base/dimensions.dart';
import '../base/tones.dart';
import '../drawings/walking_piano.dart';

/// L'avancement d'une lecture : les notes s'encrent et le piano marche au-dessus.
class SheetBeingRead extends StatelessWidget {
  const SheetBeingRead({super.key, required this.progress, required this.description});

  /// De 0 à 1.
  final double progress;
  final String description;

  static const _width = 1260.0;
  static const _height = 112.0;
  static const _piano = 210.0;

  @override
  Widget build(BuildContext context) => Semantics(
    label: description,
    value: '${(progress * 100).round()} %',
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress),
      duration: durationIn(context, Motions.highlight),
      builder: (_, t, _) => SizedBox(
        width: _width,
        height: _height + _piano * 0.76 + 10,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              bottom: 0,
              child: CustomPaint(size: const Size(_width, _height), painter: _Reading(t)),
            ),
            Positioned(
              // Les pieds du piano sont au premier tiers de son dessin.
              left: _Reading.start + t * (_width - _Reading.start) - _piano * 0.42,
              bottom: _height - 20,
              child: const WalkingPiano(pose: PianoPose.walking, tempo: 90, size: _piano),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Reading extends CustomPainter {
  const _Reading(this.progress);

  static const start = 62.0;
  static const _top = 34.0;
  static const _bottom = _top + 48;
  static const _notes = 32;
  static const _degrees = [2, 4, 3, 1];
  static final _clef = readSvgPath(clefPath);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final staff = Paint()
      ..color = Tones.staff
      ..strokeWidth = 1.2;
    for (var y = _top; y <= _bottom; y += 12) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), staff);
    }
    final measure = (size.width - start) / 8;
    canvas.drawLine(const Offset(0, _top), const Offset(0, _bottom), staff);
    for (var m = 1; m <= 8; m++) {
      final x = start + m * measure;
      canvas.drawLine(Offset(x, _top), Offset(x, _bottom), staff);
    }
    canvas.save();
    canvas.translate(8, _top - 15);
    canvas.scale(0.82);
    canvas.drawPath(_clef, Paint()..color = Tones.ink);
    canvas.restore();
    for (var n = 0; n < _notes; n++) {
      _note(canvas, start + 22 + (n ~/ 4) * measure + n % 4 * (measure - 22) / 4, n);
    }
  }

  void _note(Canvas canvas, double x, int rank) {
    final ink = Paint()..color = rank < progress * _notes ? Tones.ink : Tones.darkPaper;
    final y = _bottom - (_degrees[rank % 4] - 2) * 6;
    canvas.drawLine(Offset(x + 7, y), Offset(x + 7, y - 38), ink..strokeWidth = 2);
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(-0.384);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 16, height: 11.5), ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Reading old) => old.progress != progress;
}
