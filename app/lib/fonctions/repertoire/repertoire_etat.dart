import 'package:meta/meta.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Geste;

/// Ce qu'on fait au morceau choisi.
enum Geste { feuilleter, renommer, supprimer }

@immutable
class EtatRepertoire {
  const EtatRepertoire({
    this.morceaux,
    this.choisi = 0,
    this.geste = Geste.feuilleter,
    this.titre = '',
    this.compositeur = '',
    this.abime = false,
  });

  /// `null` pendant la première lecture.
  final List<Rangement>? morceaux;
  final int choisi;
  final Geste geste;

  /// Ce que l'utilisateur écrit pendant qu'il renomme.
  final String titre;
  final String compositeur;

  /// Un fichier de progression illisible a été mis de côté.
  final bool abime;

  Rangement? get actuel => morceaux?.elementAtOrNull(choisi);

  EtatRepertoire copie({
    List<Rangement>? morceaux,
    int? choisi,
    Geste? geste,
    String? titre,
    String? compositeur,
  }) => EtatRepertoire(
    morceaux: morceaux ?? this.morceaux,
    choisi: choisi ?? this.choisi,
    geste: geste ?? this.geste,
    titre: titre ?? this.titre,
    compositeur: compositeur ?? this.compositeur,
    abime: abime,
  );
}
