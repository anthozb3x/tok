import 'package:meta/meta.dart';

import '../download/download.dart';

/// A version number, like `0.2.0`.
@immutable
class Version implements Comparable<Version> {
  const Version(this.major, this.minor, this.patch);

  /// Reads `0.2.0` or `v0.2.0`. `null` for anything else, previews included.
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

/// A published version, newer than the user's.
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

  /// In bytes.
  final int size;

  /// The SHA-256 of the installer.
  final String checksum;
}

/// Looks for, downloads and installs a new version.
abstract interface class Updater {
  /// `null` if there is nothing new, or no connection.
  Future<NewVersion?> search();
  Download download(NewVersion newVersion);

  /// Launches the downloaded installer and closes Tok. False if the installer does not open.
  Future<bool> install(NewVersion newVersion);
}
