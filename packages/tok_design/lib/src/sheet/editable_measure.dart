import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../base/svg_path.dart';
import '../base/shapes.g.dart';
import '../base/tones.dart';
import '../keyboard/keyboard_geometry.dart';
import '../controls/actionable.dart';
import 'figures.dart';

/// A note of the editor. Without [midi], it is a rest. Times are in quarter notes.
typedef EditableNote = ({int? midi, double start, double duration, String name});

/// A simplified measure where a note is chosen. The real drawing comes back once confirmed.
class EditableMeasure extends StatelessWidget {
  const EditableMeasure({
    super.key,
    required this.notes,
    required this.chosen,
    required this.beats,
    required this.low,
    required this.onChoice,
  });

  final List<EditableNote> notes;
  final int chosen;

  /// The duration the time signature expects.
  final double beats;

  /// In bass clef, for the left hand.
  final bool low;
  final ValueChanged<int> onChoice;

  static const _size = Size(560, 190);
  static const _margin = 84.0;

  double _x(EditableNote n) {
    final end = notes.fold(beats, (m, n) => n.start + n.duration > m ? n.start + n.duration : m);
    return _margin + n.start / end * (_size.width - _margin - 10) + 16;
  }

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: _size,
    child: Stack(
      children: [
        CustomPaint(size: _size, painter: _Staff(low)),
        for (final (i, n) in notes.indexed)
          Positioned(
            left: _x(n) - 20,
            width: 44,
            top: 0,
            bottom: 0,
            child: ButtonSurface(
              name: '${n.name}, ${figureName(n.duration)}',
              chosen: i == chosen,
              radius: 17,
              action: () => onChoice(i),
              keys: {
                LogicalKeyboardKey.arrowRight: () => onChoice(chosen + 1),
                LogicalKeyboardKey.arrowLeft: () => onChoice(chosen - 1),
              },
              child: CustomPaint(
                painter: _Note(n, chosen: i == chosen, low: low),
              ),
            ),
          ),
      ],
    ),
  );
}

const _top = 71.0;
const _step = 6.0;
const _bottom = _top + 8 * _step;

/// The bottom of the staff is an E in treble clef, a G in bass clef.
double _pitchOf(int midi, {required bool low}) =>
    _bottom - (whiteRank(midi) - whiteRank(low ? 43 : 64)) * _step;

class _Staff extends CustomPainter {
  const _Staff(this.low);

  final bool low;
  static final _clef = readSvgPath(clefPath);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = Tones.staff
      ..strokeWidth = 1.2;
    for (var y = _top; y <= _bottom; y += 2 * _step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), stroke);
    }
    canvas
      ..drawLine(const Offset(0.6, _top), const Offset(0.6, _bottom), stroke)
      ..drawLine(Offset(size.width - 0.6, _top), Offset(size.width - 0.6, _bottom), stroke);
    if (low) {
      paintSymbol(canvas, MusicalSymbol.bassClef, const Offset(12, _top + 2 * _step), 48);
      return;
    }
    canvas
      ..save()
      ..translate(8, _top - 15)
      ..scale(0.82)
      ..drawPath(_clef, Paint()..color = Tones.ink)
      ..restore();
  }

  @override
  bool shouldRepaint(_Staff old) => old.low != low;
}

class _Note extends CustomPainter {
  const _Note(this.note, {required this.chosen, required this.low});

  final EditableNote note;
  final bool chosen;
  final bool low;

  @override
  void paint(Canvas canvas, Size size) {
    if (chosen) {
      canvas.drawRRect(
        RRect.fromRectAndRadius((Offset.zero & size).deflate(4), const Radius.circular(17)),
        Paint()..color = Tones.darkPaper,
      );
    }
    final midi = note.midi;
    if (midi == null) {
      paintRest(canvas, note.duration, const Offset(20, _top + 4 * _step));
      return;
    }
    // Far from the staff, a note stays at the edge: its name and its key tell it apart.
    final y = _pitchOf(midi, low: low).clamp(14.0, size.height - 14);
    final supplement = Paint()
      ..color = Tones.ink
      ..strokeWidth = 1.6;
    for (var l = _bottom + 2 * _step; l <= y + 0.1; l += 2 * _step) {
      canvas.drawLine(Offset(8, l), Offset(32, l), supplement);
    }
    for (var l = _top - 2 * _step; l >= y - 0.1; l -= 2 * _step) {
      canvas.drawLine(Offset(8, l), Offset(32, l), supplement);
    }
    if (isBlackKey(midi)) {
      paintSymbol(canvas, MusicalSymbol.sharp, Offset(0, y), 40);
    }
    paintFigure(canvas, note.duration, Offset(20, y), Tones.ink, downward: y < _top + 4 * _step);
  }

  @override
  bool shouldRepaint(_Note old) => old.note != note || old.chosen != chosen || old.low != low;
}
