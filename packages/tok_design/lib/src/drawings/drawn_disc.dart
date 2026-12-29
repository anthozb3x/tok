import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../../translation.dart';
import '../base/inking.dart';
import '../base/dimensions.dart';
import '../base/tones.dart';

/// The velocities of an engraved take, from 0 to 1, in the order of the notes.
typedef Groove = List<double>;

/// A disc: one slot per passage, and a trace in the engraved ones.
class DrawnDisc extends StatelessWidget {
  const DrawnDisc({
    super.key,
    required this.grooves,
    this.size = 204,
    this.last,
    this.trace = false,
    this.contour = false,
  });

  /// One groove per slot, or `null` if it is not engraved.
  final List<Groove?> grooves;
  final double size;

  /// The slot put forward: the last engraved.
  final int? last;

  /// The [last] groove is traced in one turn.
  final bool trace;

  /// A paper ring, for the ink screen.
  final bool contour;

  @override
  Widget build(BuildContext context) {
    final engraved = grooves.nonNulls.length;
    return Semantics(
      image: true,
      label: trn(
        engraved,
        'Disc, {0} passage engraved of {1}',
        'Disc, {0} passages engraved of {1}',
        [grooves.length],
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: trace ? 0 : 1, end: 1),
        duration: durationIn(context, trace ? Motions.groove : Duration.zero),
        builder: (_, progress, _) =>
            CustomPaint(size: Size.square(size), painter: _Disc(grooves, last, progress, contour)),
      ),
    );
  }
}

class _Disc extends CustomPainter {
  const _Disc(this.grooves, this.last, this.progress, this.contour);

  static const _points = 300;
  static const _edge = 103.0;
  static const _center = 39.0;

  final List<Groove?> grooves;
  final int? last;
  final double progress;
  final bool contour;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 220);
    canvas.translate(110, 110);
    final ink = Paint()..color = Tones.ink;
    final paper = Paint()..color = Tones.paper;
    if (contour) canvas.drawCircle(Offset.zero, 110.5, paper);
    canvas.drawCircle(Offset.zero, 108, ink);
    final steps = (_edge - _center) / max(1, grooves.length);
    final empty = _stroke(Tones.groove, 1);
    for (var i = 0; i <= grooves.length; i++) {
      canvas.drawCircle(Offset.zero, _edge - i * steps, empty);
    }
    final before = last ?? grooves.lastIndexWhere((s) => s != null);
    for (final (i, groove) in grooves.indexed) {
      if (groove == null || groove.isEmpty) continue;
      final tour = i == before ? progress : 1.0;
      canvas.drawPath(
        _trace(groove, _edge - (i + 0.5) * steps, min(5.6, steps * 0.35), tour),
        i == before ? _stroke(Tones.paper, 2.2) : _stroke(Tones.staff, 1.3),
      );
    }
    canvas.drawCircle(Offset.zero, 33, paper);
    canvas.rotate(38 * pi / 180);
    canvas.drawOval(const Rect.fromLTRB(-6, -14, 6, 14), ink);
  }

  Paint _stroke(Color tone, double thickness) => Paint()
    ..color = tone
    ..style = PaintingStyle.stroke
    ..strokeWidth = thickness;

  /// Every other tooth goes outwards, further as the note is louder.
  Path _trace(Groove groove, double radius, double amplitude, double tour) {
    final points = <Offset>[];
    for (var i = 0; i < _points * tour; i++) {
      final angle = i / _points * 2 * pi - pi / 2;
      final force = groove[i * groove.length ~/ _points].clamp(0.0, 1.0);
      final grain = 0.55 + 0.45 * sin(i * 1.7);
      final r = radius + (i.isEven ? -1 : 1) * amplitude * (0.25 + 0.75 * force) * grain;
      points.add(Offset(r * cos(angle), r * sin(angle)));
    }
    return Path()..addPolygon(points, tour >= 1);
  }

  @override
  bool shouldRepaint(_Disc old) =>
      old.grooves != grooves ||
      old.last != last ||
      old.progress != progress ||
      old.contour != contour;
}
