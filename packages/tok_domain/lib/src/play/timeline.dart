import '../sheet/values.dart';

/// Relie l'horloge à la partition : à telle heure, on en est à telle noire.
class Timeline {
  const Timeline({required this.initial, required this.time, required this.tempo});

  /// En noires. Négatif pendant un décompte au tout début du morceau.
  final double initial;
  final Duration time;
  final Tempo tempo;

  double position(Duration now) => initial + (now - time).inMicroseconds * tempo.perMinute / 60e6;

  Duration timeOf(double beats) =>
      time + Duration(microseconds: ((beats - initial) * 60e6 / tempo.perMinute).round());

  /// La même position, à une autre vitesse.
  Timeline atTempo(Tempo added, Duration now) =>
      Timeline(initial: position(now), time: now, tempo: added);
}
