import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../base/inking.dart';
import '../base/hatching.dart';
import '../base/dimensions.dart';
import '../base/tones.dart';
import 'drawing.dart';

enum NoteState { upcoming, toPlay, played, missed, doubtful }

/// Paints a Verovio sheet. Changing [states] or [steps] does not read the drawing again.
///
/// It fills the given room. A ribbon too long for its height slides and follows [steps].
class DrawnSheet extends StatelessWidget {
  const DrawnSheet({
    super.key,
    required this.drawing,
    required this.description,
    this.states = const {},
    this.ties = const {},
    this.steps = const [],
    this.highlightedMeasure,
    this.singleMeasure,
    this.ribbon = false,
  });

  final Drawing drawing;

  /// Read by screen readers.
  final String description;
  final Map<String, NoteState> states;

  /// For every note absorbed by a tie, the note that starts it: they share a state.
  final Map<String, String> ties;

  /// The notes to play now, under the highlight.
  final List<String> steps;

  /// The rank of a measure to highlight, from 0.
  final int? highlightedMeasure;

  /// The rank of a measure to show alone, enlarged.
  final int? singleMeasure;
  final bool ribbon;

  Rect? get _target {
    final measure = highlightedMeasure;
    if (measure != null && measure < drawing.measures.length) {
      return drawing.measures[measure].inflate(Drawing.margin);
    }
    return drawing.strip(steps);
  }

  @override
  Widget build(BuildContext context) {
    final target = _target;
    return Semantics(
      image: true,
      label: description,
      child: target == null
          ? _paint(null)
          : TweenAnimationBuilder<Rect?>(
              tween: RectTween(end: target),
              duration: durationIn(context, Motions.highlight),
              curve: Motions.highlightCurve,
              builder: (_, strip, _) => _paint(strip),
            ),
    );
  }

  Widget _paint(Rect? strip) => CustomPaint(
    size: Size.infinite,
    painter: SheetPainter(
      drawing: drawing,
      states: states,
      ties: ties,
      strip: strip,
      ribbon: ribbon,
      frame: singleMeasure == null ? null : drawing.measureFrame(singleMeasure!),
    ),
  );
}

class SheetPainter extends CustomPainter {
  const SheetPainter({
    required this.drawing,
    this.states = const {},
    this.ties = const {},
    this.strip,
    this.ribbon = false,
    this.frame,
  });

  final Drawing drawing;
  final Map<String, NoteState> states;
  final Map<String, String> ties;
  final Rect? strip;
  final bool ribbon;

  /// The part of the drawing to show. By default, all of it.
  final Rect? frame;

  @override
  void paint(Canvas canvas, Size size) {
    final (scale, origin) = _frame(size);
    canvas.save();
    if (ribbon) canvas.clipRect(Offset.zero & size);
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);
    // A single measure hides its neighbors.
    if (frame != null) canvas.clipRect(frame!);
    if (strip != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(strip!, const Radius.circular(17)),
        Paint()..color = Tones.darkPaper,
      );
    }
    // Of a long row, only what shows is painted.
    final left = -origin.dx / scale;
    final right = left + size.width / scale;
    for (final (offset, part) in drawing.parts) {
      if (ribbon && (offset.dx > right || offset.dx + part.size.width < left)) continue;
      canvas.save();
      canvas.translate(offset.dx, offset.dy);
      for (final t in part.traces) {
        _paint(canvas, t);
      }
      canvas.restore();
    }
    for (final MapEntry(key: id, value: state) in states.entries) {
      final place = drawing.notes[id];
      if (state == NoteState.doubtful && place != null) _surround(canvas, place);
    }
    canvas.restore();
  }

  (double, Offset) _frame(Size size) {
    final zone = frame;
    if (zone != null) {
      final scale = min(size.width / zone.width, size.height / zone.height);
      final center = size.center(Offset.zero);
      return (scale, center - zone.center * scale);
    }
    final byPitch = size.height / drawing.size.height;
    if (ribbon && drawing.size.width * byPitch > size.width) {
      final long = drawing.size.width * byPitch;
      final tracking = size.width / 2 - (strip?.center.dx ?? 0) * byPitch;
      return (byPitch, Offset(tracking.clamp(size.width - long, 0), 0));
    }
    final scale = min(byPitch, size.width / drawing.size.width);
    final remaining = Offset(
      size.width - drawing.size.width * scale,
      size.height - drawing.size.height * scale,
    );
    return (scale, remaining / 2);
  }

  NoteState? _state(Trace t) => t.note == null ? null : states[ties[t.note] ?? t.note];

  void _paint(Canvas canvas, Trace t) {
    if (t.text != null) return t.text!.paint(canvas, t.origin);
    final state = _state(t);
    final path = t.path!;
    if (state == NoteState.missed && t.role == Role.head) return _strike(canvas, path);
    final tone = t.role == Role.staff
        ? Tones.staff
        : state == NoteState.played
        ? Tones.alreadyPlayed
        : Tones.ink;
    final brush = Paint()..color = tone;
    if (t.full) canvas.drawPath(path, brush);
    if (t.thickness > 0) {
      brush
        ..style = PaintingStyle.stroke
        ..strokeWidth = t.thickness
        ..strokeCap = t.tip
        ..strokeJoin = t.join;
      canvas.drawPath(path, brush);
    }
  }

  /// A missed head grows a little and fills with hatching.
  void _strike(Canvas canvas, Path head) {
    final center = head.getBounds().center;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.38);
    final zone = Rect.fromCenter(center: Offset.zero, width: 25, height: 17);
    paintHatching(canvas, Path()..addOval(zone), thickness: 3, steps: 7);
    canvas.drawOval(
      zone,
      Paint()
        ..color = Tones.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    canvas.restore();
  }

  void _surround(Canvas canvas, Rect place) => canvas.drawRRect(
    RRect.fromRectAndRadius(place.inflate(8), const Radius.circular(10)),
    Paint()
      ..color = Tones.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3,
  );

  @override
  bool shouldRepaint(SheetPainter old) =>
      old.drawing != drawing ||
      old.strip != strip ||
      old.ribbon != ribbon ||
      old.frame != frame ||
      !mapEquals(old.states, states);
}
