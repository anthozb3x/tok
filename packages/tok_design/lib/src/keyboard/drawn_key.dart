import 'package:flutter/widgets.dart';

import '../base/inking.dart';
import '../base/hatching.dart';
import '../base/dimensions.dart';
import '../base/tones.dart';
import '../base/typo.dart';

enum PianoKeyState { normal, toPlay, wrong, off }

/// Le fond derrière les touches.
Color readsKeyboard(BuildContext context) =>
    Inking.isInverted(context) ? Tones.ink : Tones.readsKeyboard;

/// Une touche. Enfoncée, elle descend de 6 px.
class DrawnKey extends StatelessWidget {
  const DrawnKey({
    super.key,
    required this.black,
    required this.state,
    required this.pressed,
    this.name,
  });

  final bool black;
  final PianoKeyState state;
  final bool pressed;
  final String? name;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: pressed ? 6 : 0),
    duration: durationIn(context, Motions.pianoKey),
    curve: Motions.keyCurve,
    builder: (context, descent, child) =>
        Transform.translate(offset: Offset(0, descent), child: child),
    child: CustomPaint(
      painter: _Key(
        black: black,
        state: state,
        pressed: pressed,
        contour: Inking.isInverted(context) ? Tones.lightPaper : Tones.readsKeyboard,
      ),
      child: name == null
          ? null
          : Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: black ? 18 : 24),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    name!,
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: Typo.action(
                      black || state == PianoKeyState.toPlay ? Tones.paper : Tones.ink,
                    ),
                  ),
                ),
              ),
            ),
    ),
  );
}

class _Key extends CustomPainter {
  const _Key({
    required this.black,
    required this.state,
    required this.pressed,
    required this.contour,
  });

  final bool black;
  final PianoKeyState state;
  final bool pressed;
  final Color contour;

  @override
  void paint(Canvas canvas, Size size) => black ? _black(canvas, size) : _white(canvas, size);

  void _white(Canvas canvas, Size size) {
    final shape = _shape(Rect.fromLTRB(1.5, 0, size.width - 1.5, size.height - 8), 12);
    if (state == PianoKeyState.wrong) return paintHatching(canvas, shape);
    final tone = switch (state) {
      PianoKeyState.toPlay => Tones.ink,
      PianoKeyState.off => Tones.offKey,
      _ => pressed ? Tones.darkPaper : Tones.lightPaper,
    };
    canvas.drawPath(shape, Paint()..color = tone);
  }

  void _black(Canvas canvas, Size size) {
    final zone = Offset.zero & size;
    canvas.drawPath(_shape(zone.inflate(3), size.width / 2 + 3), Paint()..color = contour);
    final shape = _shape(zone, size.width / 2);
    if (state == PianoKeyState.wrong) return paintHatching(canvas, shape, thickness: 4, steps: 9);
    canvas.drawPath(shape, Paint()..color = Tones.ink);
    // Une touche noire est déjà pleine : un point clair dit « joue-moi ».
    if (state == PianoKeyState.toPlay) {
      canvas.drawCircle(
        Offset(size.width / 2, size.height * 0.62),
        size.width * 0.24,
        Paint()..color = Tones.lightPaper,
      );
    }
  }

  Path _shape(Rect zone, double radius) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        zone,
        bottomLeft: Radius.circular(radius),
        bottomRight: Radius.circular(radius),
      ),
    );

  @override
  bool shouldRepaint(_Key old) =>
      old.state != state || old.pressed != pressed || old.contour != contour;
}
