import 'package:meta/meta.dart';
import 'package:tok_domaine/tok_domaine.dart';

/// Où en est l'ajout d'un morceau.
@immutable
sealed class EtatImport {
  const EtatImport();

  /// Un mot pour le répertoire quand l'import vit sa vie en fond.
  String? get nouvelle => null;
}

final class ChoixDuFichier extends EtatImport {
  const ChoixDuFichier();
}

/// Ce fichier est déjà dans le répertoire.
final class DejaLa extends EtatImport {
  const DejaLa(this.fichier, this.fiche);
  final String fichier;
  final FicheMorceau fiche;
}

final class LectureEnCours extends EtatImport {
  const LectureEnCours({this.avancement});
  final Avancement? avancement;

  /// Lire un fichier est presque instantané, reconnaître des photos est long.
  double get avancee => switch (avancement) {
    (etape: 'photo', :final fait, :final total) when total > 0 => 0.9 * fait / total,
    (etape: 'dessin', :final fait, :final total) when total > 0 => 0.1 + 0.9 * fait / total,
    null => 0,
    _ => 0.1,
  };

  @override
  String get nouvelle => 'Je lis ton morceau, ${(avancee * 100).round()} %';
}

final class MorceauPret extends EtatImport {
  const MorceauPret(this.fiche, {required this.titre, required this.compositeur});
  final FicheMorceau fiche;
  final String titre;
  final String compositeur;

  MorceauPret copie({String? titre, String? compositeur}) =>
      MorceauPret(fiche, titre: titre ?? this.titre, compositeur: compositeur ?? this.compositeur);

  @override
  String get nouvelle => 'Ton morceau est prêt';
}

final class ImportRate extends EtatImport {
  const ImportRate(this.echec);
  final EchecImport echec;

  @override
  String get nouvelle => 'L’import a raté';
}
