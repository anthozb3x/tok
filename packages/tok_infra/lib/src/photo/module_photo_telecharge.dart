import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:tok_domaine/tok_domaine.dart';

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
  Telechargement telecharger() => _TelechargementHttp(this);
}

class _TelechargementHttp implements Telechargement {
  _TelechargementHttp(this._module) {
    fin = _executer();
  }

  final ModulePhotoTelecharge _module;
  final _avancee = StreamController<double>.broadcast();
  bool _annule = false;

  @override
  Stream<double> get avancee => _avancee.stream;
  @override
  late final Future<EchecModule?> fin;
  @override
  void annuler() => _annule = true;

  Future<EchecModule?> _executer() async {
    final racine = _module._dossier.parent;
    final archive = File(p.join(racine.path, 'module.zip.partiel'));
    final chantier = Directory('${_module._dossier.path}.chantier');
    try {
      await racine.create(recursive: true);
      final echec = await _recevoir(archive);
      if (echec != null) return echec;
      final empreinte = await sha256.bind(archive.openRead()).first;
      if ('$empreinte' != _module._empreinte) return EchecModule.abime;
      if (chantier.existsSync()) await chantier.delete(recursive: true);
      await extractFileToDisk(archive.path, chantier.path);
      if (!Platform.isWindows) await Process.run('chmod', ['-R', 'u+x', chantier.path]);
      // Le dossier ne prend son nom qu'une fois complet.
      await chantier.rename(_module._dossier.path);
      return null;
    } on SocketException {
      return EchecModule.reseau;
    } on HttpException {
      return EchecModule.reseau;
    } on TlsException {
      return EchecModule.reseau;
    } on TimeoutException {
      return EchecModule.reseau;
    } on FileSystemException {
      return EchecModule.disque;
    } on Exception {
      return EchecModule.abime;
    } finally {
      if (archive.existsSync()) archive.deleteSync();
      if (chantier.existsSync()) chantier.deleteSync(recursive: true);
      await _avancee.close();
    }
  }

  Future<EchecModule?> _recevoir(File archive) async {
    final requete = await _module._client.getUrl(Uri.parse(_module._adresse));
    final reponse = await requete.close().timeout(const Duration(seconds: 30));
    if (reponse.statusCode != HttpStatus.ok) return EchecModule.reseau;
    final total = _module.taille > 0 ? _module.taille : reponse.contentLength;
    final sortie = archive.openWrite();
    var recu = 0;
    try {
      await for (final bloc in reponse.timeout(const Duration(seconds: 60))) {
        if (_annule) return EchecModule.annule;
        sortie.add(bloc);
        recu += bloc.length;
        // Sans cette attente, un disque lent remplirait la mémoire.
        if (recu % (1 << 22) < bloc.length) await sortie.flush();
        if (total > 0) _avancee.add((recu / total).clamp(0, 1).toDouble());
      }
    } finally {
      await sortie.close();
    }
    return null;
  }
}
