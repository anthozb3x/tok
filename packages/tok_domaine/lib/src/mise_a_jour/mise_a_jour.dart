import 'package:meta/meta.dart';

import '../telechargement/telechargement.dart';

/// Un numéro de version, comme `0.2.0`.
@immutable
class Version implements Comparable<Version> {
  const Version(this.majeure, this.mineure, this.correctif);

  /// Lit `0.2.0` ou `v0.2.0`. `null` pour tout le reste, essais compris.
  static Version? lire(String texte) {
    final trouve = RegExp(r'^v?(\d{1,6})\.(\d{1,6})\.(\d{1,6})$').firstMatch(texte);
    if (trouve == null) return null;
    return Version(int.parse(trouve[1]!), int.parse(trouve[2]!), int.parse(trouve[3]!));
  }

  final int majeure;
  final int mineure;
  final int correctif;

  @override
  int compareTo(Version other) => majeure != other.majeure
      ? majeure.compareTo(other.majeure)
      : mineure != other.mineure
      ? mineure.compareTo(other.mineure)
      : correctif.compareTo(other.correctif);

  @override
  bool operator ==(Object other) => other is Version && compareTo(other) == 0;
  @override
  int get hashCode => Object.hash(majeure, mineure, correctif);
  @override
  String toString() => '$majeure.$mineure.$correctif';
}

/// Une version publiée, plus récente que celle de l'utilisateur.
@immutable
class NouvelleVersion {
  const NouvelleVersion({
    required this.version,
    required this.adresse,
    required this.taille,
    required this.empreinte,
  });

  final Version version;
  final String adresse;

  /// En octets.
  final int taille;

  /// Le SHA-256 de l'installeur.
  final String empreinte;
}

/// Cherche, télécharge et installe une nouvelle version.
abstract interface class MiseAJour {
  /// `null` s'il n'y a rien de neuf, ou pas de connexion.
  Future<NouvelleVersion?> chercher();
  Telechargement telecharger(NouvelleVersion nouvelle);

  /// Lance l'installeur téléchargé et ferme Tok. Faux si l'installeur ne s'ouvre pas.
  Future<bool> installer(NouvelleVersion nouvelle);
}
