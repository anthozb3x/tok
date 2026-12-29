import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;
import 'package:tok_domaine/tok_domaine.dart';

import '../telechargement/telechargement_verifie.dart';

/// Le module photo, téléchargé dans le dossier des données. [fiche] est `module_photo.json` :
/// version, adresse, taille et empreinte de l'archive.
class ModulePhotoTelecharge implements ModulePhoto {
  ModulePhotoTelecharge(this._donnees, String fiche, {String? adresse, HttpClient? client})
    : _client = client ?? HttpClient() {
    if (jsonDecode(fiche) case {
      'version': final int version,
      'adresse': final String adresseEcrite,
      'taille': final int taille,
      'sha256': final String empreinte,
    }) {
      _version = version;
      _adresse = adresse ?? adresseEcrite;
      this.taille = taille;
      _empreinte = empreinte;
    } else {
      throw const FormatException('module_photo.json abîmé');
    }
  }

  final String _donnees;
  final HttpClient _client;
  late final int _version;
  late final String _adresse;
  late final String _empreinte;

  @override
  late final int taille;

  Directory get _dossier => Directory(p.join(_donnees, 'module-photo', 'v$_version'));
  String get _lecteur => p.join(_dossier.path, Platform.isWindows ? 'lecteur.exe' : 'lecteur');

  @override
  bool get installe => File(_lecteur).existsSync();
  @override
  bool get publie => _adresse.isNotEmpty;
  @override
  List<String> get commande => [_lecteur];

  @override
  Telechargement telecharger() => TelechargementVerifie(
    client: _client,
    adresse: _adresse,
    taille: taille,
    empreinte: _empreinte,
    partiel: File(p.join(_dossier.parent.path, 'module.zip.partiel')),
    poser: _deballer,
  );

  Future<void> _deballer(File archive) async {
    final chantier = Directory('${_dossier.path}.chantier');
    try {
      if (chantier.existsSync()) await chantier.delete(recursive: true);
      await extractFileToDisk(archive.path, chantier.path);
      if (!Platform.isWindows) await Process.run('chmod', ['-R', 'u+x', chantier.path]);
      // Le dossier ne prend son nom qu'une fois complet.
      await chantier.rename(_dossier.path);
    } finally {
      if (chantier.existsSync()) chantier.deleteSync(recursive: true);
    }
  }
}
