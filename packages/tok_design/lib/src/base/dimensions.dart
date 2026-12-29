import 'package:flutter/animation.dart';

/// The dimensions the screens share, in logical pixels.
abstract final class Dimensions {
  static const keyboard = 196.0;
  static const blackKey = 122.0;
  static const header = 84.0;
  static const margin = 28.0;
  static const button = 46.0;
  static const cardRadius = 22.0;
  static const sheet = 960.0;
  static const sleeve = 190.0;
  static const piano = 262.0;

  /// What a label takes above the keyboard: button, line and gaps.
  static const labels = 78.0;

  /// The air between the content and what surrounds it.
  static const air = 10.0;
}

/// The durations and curves of docs/design/README.md.
abstract final class Motions {
  static const page = Duration(milliseconds: 780);
  static const zoom = Duration(milliseconds: 900);
  static const ink = Duration(milliseconds: 600);
  static const pianoKey = Duration(milliseconds: 120);
  static const highlight = Duration(milliseconds: 300);
  static const groove = Duration(milliseconds: 1800);
  static const wave = Duration(milliseconds: 1200);
  static const waveOffset = Duration(milliseconds: 34);

  static const pageCurve = Curves.easeInOut;
  static const zoomCurve = Cubic(0.7, 0, 0.2, 1);
  static const keyCurve = Cubic(0.3, 1.6, 0.5, 1);
  static const highlightCurve = Cubic(0.3, 1.3, 0.6, 1);
}
