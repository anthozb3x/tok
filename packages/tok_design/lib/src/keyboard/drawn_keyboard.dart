import 'dart:math';

import 'package:flutter/widgets.dart';

import '../base/inking.dart';
import '../base/dimensions.dart';
import 'keyboard_geometry.dart';
import 'drawn_key.dart';

/// The keyboard at the bottom of the screen. Changing [span] zooms.
class DrawnKeyboard extends StatefulWidget {
  const DrawnKeyboard({
    super.key,
    this.span = KeySpan.complete,
    this.states = const {},
    this.pressed = const {},
    this.names = const {},
    this.off = false,
    this.wave = false,
    this.onPress,
    this.onRelease,
  });

  final KeySpan span;
  final Map<int, PianoKeyState> states;
  final Set<int> pressed;
  final Map<int, String> names;
  final bool off;

  /// A wave runs along the keys, after an engraved take.
  final bool wave;
  final ValueChanged<int>? onPress;
  final ValueChanged<int>? onRelease;

  @override
  State<DrawnKeyboard> createState() => _DrawnKeyboardState();
}

class _DrawnKeyboardState extends State<DrawnKeyboard> with TickerProviderStateMixin {
  late final _zoom = AnimationController(vsync: this, value: 1);
  late final _wave = AnimationController(
    vsync: this,
    duration: Motions.wave + Motions.waveOffset * widget.span.number,
  );
  late KeySpan _since = widget.span;
  final _fingers = <int, int>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _launchWave();
  }

  @override
  void didUpdateWidget(DrawnKeyboard old) {
    super.didUpdateWidget(old);
    if (old.span != widget.span) {
      _since = old.span;
      _zoom.duration = durationIn(context, Motions.zoom);
      _zoom.forward(from: 0);
    }
    if (!old.wave) _launchWave();
  }

  void _launchWave() {
    final animated = durationIn(context, Motions.wave) > Duration.zero;
    if (widget.wave && animated && _wave.isDismissed) _wave.forward();
  }

  @override
  void dispose() {
    _zoom.dispose();
    _wave.dispose();
    super.dispose();
  }

  KeyboardGeometry _geometry(double width) {
    final t = Motions.zoomCurve.transform(_zoom.value);
    double between(int a, int b) => a + (b - a) * t;
    return KeyboardGeometry(
      between(whiteRank(_since.first), whiteRank(widget.span.first)),
      between(_since.number, widget.span.number),
      width,
    );
  }

  double _rise(int midi) {
    if (!_wave.isAnimating) return 0;
    final rank = whiteRank(midi) - whiteRank(widget.span.first);
    final ms = _wave.value * _wave.duration!.inMilliseconds;
    final t = (ms - rank * Motions.waveOffset.inMilliseconds) / 1200;
    return t <= 0 || t >= 1 ? 0 : -14 * sin(pi * Curves.easeInOut.transform(t));
  }

  void _onPointerDown(PointerDownEvent e, KeyboardGeometry geometry) {
    final midi = geometry.keyUnder(e.localPosition, Dimensions.blackKey);
    _fingers[e.pointer] = midi;
    widget.onPress?.call(midi);
  }

  void _release(PointerEvent e) {
    final midi = _fingers.remove(e.pointer);
    if (midi != null) widget.onRelease?.call(midi);
  }

  Widget _pianoKey(int midi, KeyboardGeometry geometry) => Positioned(
    key: ValueKey(midi),
    left: geometry.left(midi),
    width: geometry.widthOf(midi),
    top: _rise(midi),
    height: isBlackKey(midi) ? Dimensions.blackKey : Dimensions.keyboard,
    child: DrawnKey(
      black: isBlackKey(midi),
      state: widget.off ? PianoKeyState.off : widget.states[midi] ?? PianoKeyState.normal,
      pressed: widget.pressed.contains(midi),
      name: widget.names[midi],
    ),
  );

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, constraints) => AnimatedBuilder(
        animation: Listenable.merge([_zoom, _wave]),
        builder: (context, _) {
          final geometry = _geometry(constraints.maxWidth);
          final start = geometry.start.floor();
          final end = (geometry.start + geometry.number).ceil() - 1;
          final keys = [for (var m = whiteKey(start); m <= whiteKey(end); m++) m];
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _onPointerDown(e, geometry),
            onPointerUp: _release,
            onPointerCancel: _release,
            child: ColoredBox(
              color: readsKeyboard(context),
              child: SizedBox(
                height: Dimensions.keyboard,
                width: double.infinity,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final m in keys)
                      if (!isBlackKey(m)) _pianoKey(m, geometry),
                    for (final m in keys)
                      if (isBlackKey(m)) _pianoKey(m, geometry),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
