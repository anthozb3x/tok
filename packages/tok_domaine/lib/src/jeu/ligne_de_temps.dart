import '../partition/valeurs.dart';

/// Relie l'horloge à la partition : à telle heure, on en est à telle noire.
class LigneDeTemps {
  const LigneDeTemps({required this.depart, required this.heure, required this.tempo});

  /// En noires. Négatif pendant un décompte au tout début du morceau.
  final double depart;
  final Duration heure;
  final Tempo tempo;

  double position(Duration maintenant) =>
      depart + (maintenant - heure).inMicroseconds * tempo.parMinute / 60e6;

  Duration heureDe(double noires) =>
      heure + Duration(microseconds: ((noires - depart) * 60e6 / tempo.parMinute).round());

  /// La même position, à une autre vitesse.
  LigneDeTemps auTempo(Tempo nouveau, Duration maintenant) =>
      LigneDeTemps(depart: position(maintenant), heure: maintenant, tempo: nouveau);
}
