import 'package:meta/meta.dart';
import 'package:tok_domaine/tok_domaine.dart';

/// Un morceau posé sur le pupitre, avec sa progression.
@immutable
class Pupitre {
  const Pupitre(this.ouvert, this.disque);
  final MorceauOuvert ouvert;
  final Disque disque;

  Morceau get morceau => ouvert.morceau;
  Pupitre avecDisque(Disque disque) => Pupitre(ouvert, disque);
}

class OuvrirMorceau {
  const OuvrirMorceau(this._morceaux, this._progression);
  final DepotMorceaux _morceaux;
  final DepotProgression _progression;

  /// `null` si le morceau ne se lit plus.
  Future<Pupitre?> call(IdMorceau id) async {
    final ouvert = await _morceaux.ouvrir(id);
    if (ouvert == null) return null;
    final disque = await _progression.lire(id, passages: ouvert.morceau.passages.length);
    await _progression.retenirDernier(id);
    return Pupitre(ouvert, disque);
  }
}

class GraverPrise {
  const GraverPrise(this._progression, this._calendrier);
  final DepotProgression _progression;
  final Calendrier _calendrier;

  Future<Gravure> call(Pupitre pupitre, Prise prise) async {
    final gravure = pupitre.disque.graver(prise, _calendrier.aujourdhui);
    if (gravure.meilleure == null) await _progression.garder(pupitre.ouvert.id, gravure.disque);
    return gravure;
  }
}

class CompterLeJeu {
  const CompterLeJeu(this._progression, this._calendrier);
  final DepotProgression _progression;
  final Calendrier _calendrier;

  Future<void> call(Duration duree) async {
    if (duree > Duration.zero) await _progression.ajouterTemps(_calendrier.aujourdhui, duree);
  }
}
