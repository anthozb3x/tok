import 'dart:async';

import 'gestes.dart';

/// Rejoue des gestes à leur heure, comptée depuis [lancer]. Sert aux tests et aux démonstrations.
class PartieEnregistree implements SourceNotes {
  PartieEnregistree(this.partie);

  final List<Geste> partie;
  final _gestes = StreamController<Geste>.broadcast(sync: true);
  final _attentes = <Timer>[];

  @override
  Stream<Geste> get gestes => _gestes.stream;

  void lancer() {
    arreter();
    for (final geste in partie) {
      _attentes.add(Timer(geste.heure, () => _gestes.add(geste)));
    }
  }

  void arreter() {
    for (final attente in _attentes) {
      attente.cancel();
    }
    _attentes.clear();
  }
}

/// Plusieurs sources écoutées comme une seule.
class SourcesReunies implements SourceNotes {
  SourcesReunies(List<SourceNotes> sources) {
    for (final source in sources) {
      _abonnements.add(source.gestes.listen(_gestes.add));
    }
  }

  final _gestes = StreamController<Geste>.broadcast(sync: true);
  final _abonnements = <StreamSubscription<Geste>>[];

  @override
  Stream<Geste> get gestes => _gestes.stream;

  Future<void> fermer() async {
    for (final a in _abonnements) {
      await a.cancel();
    }
    await _gestes.close();
  }
}
