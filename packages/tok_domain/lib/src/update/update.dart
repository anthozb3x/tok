import 'package:meta/meta.dart';

import '../download/download.dart';

/// Un numéro de version, comme `0.2.0`.
@immutable
class Version implements Comparable<Version> {
  const Version(this.major, this.minor, this.patch);

  /// Lit `0.2.0` ou `v0.2.0`. `null` pour tout le reste, essais compris.
  static Version? read(String text) {
    final found = RegExp(r'^v?(\d{1,6})\.(\d{1,6})\.(\d{1,6})$').firstMatch(text);
    if (found == null) return null;
    return Version(int.parse(found[1]!), int.parse(found[2]!), int.parse(found[3]!));
  }

  final int major;
  final int minor;
  final int patch;

  @override
  int compareTo(Version other) => major != other.major
      ? major.compareTo(other.major)
      : minor != other.minor
      ? minor.compareTo(other.minor)
      : patch.compareTo(other.patch);

  @override
  bool operator ==(Object other) => other is Version && compareTo(other) == 0;
  @override
  int get hashCode => Object.hash(major, minor, patch);
  @override
  String toString() => '$major.$minor.$patch';
}

/// Une version publiée, plus récente que celle de l'utilisateur.
@immutable
class NewVersion {
  const NewVersion({
    required this.version,
    required this.address,
    required this.size,
    required this.checksum,
  });

  final Version version;
  final String address;

  /// En octets.
  final int size;

  /// Le SHA-256 de l'installeur.
  final String checksum;
}

/// Cherche, télécharge et installe une nouvelle version.
abstract interface class Updater {
  /// `null` s'il n'y a rien de neuf, ou pas de connexion.
  Future<NewVersion?> search();
  Download download(NewVersion newVersion);

  /// Lance l'installeur téléchargé et ferme Tok. Faux si l'installeur ne s'ouvre pas.
  Future<bool> install(NewVersion newVersion);
}
