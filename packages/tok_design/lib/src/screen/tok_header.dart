import 'package:flutter/widgets.dart';

import '../../../translation.dart';
import '../base/inking.dart';
import '../base/dimensions.dart';
import '../base/tones.dart';
import '../controls/tok_button.dart';
import '../drawings/tok_logo.dart';
import 'ambience.dart';

/// The top of the screen: logo, navigation, tempo and keyboard status.
class TokHeader extends StatelessWidget {
  const TokHeader({
    super.key,
    this.tab,
    this.keyboardStatus,
    this.tempo,
    this.onTempo,
    this.navigation = true,
  });

  final Tab? tab;

  /// By default, the one of the [Ambience].
  final KeyboardStatus? keyboardStatus;

  /// As a percentage of the piece's tempo.
  final int? tempo;
  final VoidCallback? onTempo;
  final bool navigation;

  static Map<Tab, String> get _names => {
    Tab.piece: tr('Piece'),
    Tab.repertoire: tr('Repertoire'),
    Tab.progress: tr('Progress'),
  };

  @override
  Widget build(BuildContext context) {
    final ambience = Ambience.of(context);
    final keyboard = keyboardStatus ?? ambience.keyboardStatus;
    VoidCallback? go(Tab o) => ambience.onGo == null ? null : () => ambience.onGo!(o);
    TokButtonStyle style(Tab o) => o == tab ? TokButtonStyle.full : TokButtonStyle.simple;
    return Container(
      height: Dimensions.header,
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.margin),
      child: Row(
        children: [
          const Expanded(
            child: Align(alignment: Alignment.centerLeft, child: TokLogo()),
          ),
          if (navigation)
            for (final MapEntry(key: o, value: name) in _names.entries)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: TokButton(name, style: style(o), action: go(o)),
              ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(
                spacing: 6,
                children: [
                  if (tempo != null)
                    TokButton(tr('Tempo {0}%', [tempo]), after: const _Wheel(), action: onTempo),
                  if (navigation)
                    TokButton.round(
                      tr('Settings'),
                      icon: const _SettingsIcon(),
                      style: style(Tab.settings),
                      action: go(Tab.settings),
                    ),
                  TokButton(
                    tr(keyboard.text),
                    style: TokButtonStyle.light,
                    before: _Indicator(on: keyboard != KeyboardStatus.none),
                    action: ambience.onKeyboard,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Indicator extends StatelessWidget {
  const _Indicator({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) => Container(
    width: 11,
    height: 11,
    decoration: BoxDecoration(
      color: on ? Tones.ink : null,
      border: Border.all(color: Tones.ink, width: 2),
      shape: BoxShape.circle,
    ),
  );
}

class _Wheel extends StatelessWidget {
  const _Wheel();

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -0.436,
    child: Container(
      width: 26,
      height: 26,
      padding: const EdgeInsets.only(top: 3),
      alignment: Alignment.topCenter,
      decoration: BoxDecoration(color: Inking.stroke(context), shape: BoxShape.circle),
      child: Container(
        width: 4,
        height: 9,
        decoration: BoxDecoration(
          color: Inking.background(context),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    ),
  );
}

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon();

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(22),
    painter: _Knobs(IconTheme.of(context).color ?? Tones.ink),
  );
}

class _Knobs extends CustomPainter {
  const _Knobs(this.tone);

  final Color tone;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final stroke = Paint()
      ..color = tone
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    void line(double de, double a, double y) =>
        canvas.drawLine(Offset(de, y), Offset(a, y), stroke);
    line(3, 11, 7);
    line(19, 21, 7);
    line(3, 5, 17);
    line(13, 21, 17);
    canvas.drawCircle(const Offset(15, 7), 3.4, stroke);
    canvas.drawCircle(const Offset(9, 17), 3.4, stroke);
  }

  @override
  bool shouldRepaint(_Knobs old) => old.tone != tone;
}
