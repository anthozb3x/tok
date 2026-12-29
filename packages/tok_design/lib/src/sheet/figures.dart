import 'package:flutter/widgets.dart';

import '../base/tones.dart';
import '../base/typo.dart';
import '../controls/actionable.dart';

final _names = {4.0: 'ronde', 2.0: 'blanche', 1.0: 'noire', 0.5: 'croche', 0.25: 'double croche'};

/// « noire », « blanche pointée »… ou la durée si aucune figure ne va.
String figureName(double duration) {
  final simple = _names[duration];
  if (simple != null) return simple;
  final dotted = _names[duration / 1.5];
  return dotted == null ? '${duration.toStringAsFixed(2)} temps' : '$dotted pointée';
}

/// Les symboles de la police Leipzig, celle de Verovio.
enum MusicalSymbol {
  bassClef(0xE062),
  sharp(0xE262),
  wholeRest(0xE4E3),
  halfRest(0xE4E4),
  quarterRest(0xE4E5),
  eighthRest(0xE4E6),
  sixteenthRest(0xE4E7);

  const MusicalSymbol(this.code);
  final int code;
}

/// Pose un symbole dont la ligne de base est à [ou].
void paintSymbol(Canvas canvas, MusicalSymbol symbol, Offset folder, double body) {
  final text = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(symbol.code),
      style: TextStyle(fontFamily: 'packages/tok_design/Leipzig', fontSize: body, color: Tones.ink),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  text.paint(
    canvas,
    folder - Offset(0, text.computeDistanceToActualBaseline(TextBaseline.alphabetic)),
  );
}

/// Un silence, centré sur la ligne du milieu.
void paintRest(Canvas canvas, double duration, Offset middle) {
  final (symbol, offset) = switch (duration) {
    >= 4 => (MusicalSymbol.wholeRest, -12.0),
    >= 2 => (MusicalSymbol.halfRest, 0.0),
    >= 1 => (MusicalSymbol.quarterRest, 0.0),
    >= 0.5 => (MusicalSymbol.eighthRest, 0.0),
    _ => (MusicalSymbol.sixteenthRest, 0.0),
  };
  paintSymbol(canvas, symbol, middle + Offset(-6, offset), 48);
}

/// Une note : sa tête en [tete], sa queue, son crochet et son point.
void paintFigure(Canvas canvas, double duration, Offset head, Color tone, {bool downward = false}) {
  final stroke = Paint()
    ..color = tone
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6
    ..strokeCap = StrokeCap.round;
  canvas
    ..save()
    ..translate(head.dx, head.dy)
    ..rotate(-0.384);
  final oval = Rect.fromCenter(center: Offset.zero, width: 17, height: 11.5);
  canvas.drawOval(oval, stroke);
  if (duration < 2) canvas.drawOval(oval, Paint()..color = tone);
  canvas.restore();
  final simple = _names.containsKey(duration) ? duration : duration / 1.5;
  if (!_names.containsKey(duration) && _names.containsKey(simple)) {
    canvas.drawCircle(head + const Offset(16, -3), 2.4, Paint()..color = tone);
  }
  if (duration >= 4) return;
  final direction = downward ? -1.0 : 1.0;
  final foot = head + Offset(7.6 * direction, -2 * direction);
  final tip = head + Offset(7.6 * direction, -38 * direction);
  canvas.drawLine(foot, tip, stroke);
  for (var c = simple; c <= 0.5; c *= 2) {
    final initial = tip + Offset(0, (0.5 / simple - 0.5 / c) * 9 * direction);
    canvas.drawPath(
      Path()
        ..moveTo(initial.dx, initial.dy)
        ..relativeQuadraticBezierTo(1.5, 8 * direction, 7, 12 * direction)
        ..relativeQuadraticBezierTo(3, 5 * direction, 0, 10 * direction),
      stroke,
    );
  }
}

/// Un gros bouton pour choisir une durée.
class FigureButton extends StatelessWidget {
  const FigureButton({
    super.key,
    required this.duration,
    required this.name,
    required this.chosen,
    required this.action,
  });

  final double duration;
  final String name;
  final bool chosen;
  final VoidCallback action;

  @override
  Widget build(BuildContext context) {
    final stroke = chosen ? Tones.paper : Tones.ink;
    return ButtonSurface(
      name: name,
      chosen: chosen,
      radius: 22,
      action: action,
      child: Container(
        width: 104,
        height: 118,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: chosen ? Tones.ink : Tones.paper,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          children: [
            Expanded(
              child: CustomPaint(size: const Size(48, 56), painter: _Figure(duration, stroke)),
            ),
            Text(name, style: Typo.action(stroke)),
          ],
        ),
      ),
    );
  }
}

class _Figure extends CustomPainter {
  const _Figure(this.duration, this.tone);

  final double duration;
  final Color tone;

  @override
  void paint(Canvas canvas, Size size) =>
      paintFigure(canvas, duration, Offset(size.width / 2 - 2, size.height - 12), tone);

  @override
  bool shouldRepaint(_Figure old) => old.duration != duration || old.tone != tone;
}
