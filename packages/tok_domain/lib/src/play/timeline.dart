import '../sheet/values.dart';

/// Binds the clock to the sheet: at such a time, we are at such a quarter note.
class Timeline {
  const Timeline({required this.initial, required this.time, required this.tempo});

  /// In quarter notes. Negative during a count-in at the very start of the piece.
  final double initial;
  final Duration time;
  final Tempo tempo;

  double position(Duration now) => initial + (now - time).inMicroseconds * tempo.perMinute / 60e6;

  Duration timeOf(double beats) =>
      time + Duration(microseconds: ((beats - initial) * 60e6 / tempo.perMinute).round());

  /// The same position, at another speed.
  Timeline atTempo(Tempo added, Duration now) =>
      Timeline(initial: position(now), time: now, tempo: added);
}
