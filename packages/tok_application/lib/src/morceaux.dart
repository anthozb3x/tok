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

/// Ajoute un fichier au répertoire, ou remplace un morceau par une nouvelle version.
class AjouterMorceau {
  const AjouterMorceau(this._morceaux, this._progression);
  final DepotMorceaux _morceaux;
  final DepotProgression _progression;

  Future<FicheMorceau?> dejaLa(String fichier) => _morceaux.dejaLa(fichier);

  ImportEnCours call(String fichier) => _morceaux.ajouter(fichier);

  /// La progression reste si les notes ont gardé leurs `id`, et repart de zéro sinon.
  Future<ImportEnCours> remplacer(String fichier, IdMorceau id) async {
    final avant = await _idsDe(id);
    final enCours = _morceaux.ajouter(fichier, remplace: id);
    return ImportEnCours(
      travail: enCours.travail,
      resultat: enCours.resultat.then((resultat) async {
        if (resultat is! MorceauAjoute) return resultat;
        final apres = await _idsDe(id);
        final memesNotes = avant.length == apres.length && avant.containsAll(apres);
        if (!memesNotes) await _progression.oublier(id);
        return resultat;
      }),
    );
  }

  Future<Set<IdNote>> _idsDe(IdMorceau id) async => {
    for (final n in (await _morceaux.ouvrir(id))?.morceau.notes ?? const <Note>[]) n.id,
  };
}

class ListerRepertoire {
  const ListerRepertoire(this._morceaux, this._progression);
  final DepotMorceaux _morceaux;
  final DepotProgression _progression;

  Future<List<Rangement>> call() async => Future.wait([
    for (final fiche in await _morceaux.lister())
      _progression
          .lire(fiche.id, passages: fiche.passages)
          .then((disque) => Rangement(fiche, disque)),
  ]);
}

/// Enlève un morceau et tout ce qui a été gravé dessus.
class SupprimerMorceau {
  const SupprimerMorceau(this._morceaux, this._progression);
  final DepotMorceaux _morceaux;
  final DepotProgression _progression;

  Future<void> call(IdMorceau id) async {
    await _morceaux.supprimer(id);
    await _progression.oublier(id);
  }
}
