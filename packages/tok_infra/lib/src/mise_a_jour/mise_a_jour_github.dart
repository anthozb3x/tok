import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:tok_domaine/tok_domaine.dart';

import '../telechargement/telechargement_verifie.dart';

/// Les versions publiées dans les releases du dépôt GitHub.
class MiseAJourGithub implements MiseAJour {
  MiseAJourGithub(
    String donnees,
    this._actuelle, {
    this.derniere = 'https://api.github.com/repos/anthozb3x/tok/releases/latest',
    this.fichiers = 'https://github.com/anthozb3x/tok/releases/download/',
    HttpClient? client,
    this._quitter = _fermer,
  }) : _dossier = Directory(p.join(donnees, 'mise-a-jour')),
       _client = client ?? HttpClient();

  static const _patience = Duration(seconds: 10);

  /// En silence, sans redémarrer Windows. `/relancer` est lu par `tok.iss`.
  static const optionsDeLInstalleur = [
    '/SILENT',
    '/SUPPRESSMSGBOXES',
    '/NORESTART',
    '/CURRENTUSER',
    '/relancer=1',
  ];

  final Version _actuelle;
  final Directory _dossier;
  final HttpClient _client;
  final void Function() _quitter;

  /// Où demander la dernière version.
  final String derniere;

  /// Un installeur venu d'ailleurs est refusé.
  final String fichiers;

  static void _fermer() => exit(0);

  @override
  Future<NouvelleVersion?> chercher() async {
    try {
      // L'installeur de la dernière fois ne sert plus.
      if (_dossier.existsSync()) await _dossier.delete(recursive: true);
    } on FileSystemException {
      // Il finit peut-être de se fermer. Ce sera pour la prochaine fois.
    }
    try {
      final requete = await _client.getUrl(Uri.parse(derniere)).timeout(_patience);
      requete.headers
        ..set(HttpHeaders.userAgentHeader, 'Tok')
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final reponse = await requete.close().timeout(_patience);
      if (reponse.statusCode != HttpStatus.ok) {
        await reponse.drain<void>();
        return null;
      }
      return _lire(jsonDecode(await utf8.decodeStream(reponse).timeout(_patience)));
    } on Exception {
      // Pas de connexion, ou une réponse qu'on ne comprend pas : Tok marche sans.
      return null;
    }
  }

  NouvelleVersion? _lire(Object? release) {
    if (release case {'tag_name': final String nom, 'assets': final List<Object?> joints}) {
      final version = Version.lire(nom);
      if (version == null || version.compareTo(_actuelle) <= 0) return null;
      for (final joint in joints) {
        if (joint
            case {
              'name': final String fichier,
              'browser_download_url': final String adresse,
              'size': final int taille,
              'digest': final String empreinte,
            }
            when fichier == 'Tok-$version.exe' && adresse.startsWith(fichiers)) {
          if (!RegExp(r'^sha256:[0-9a-f]{64}$').hasMatch(empreinte)) return null;
          return NouvelleVersion(
            version: version,
            adresse: adresse,
            taille: taille,
            empreinte: empreinte.substring('sha256:'.length),
          );
        }
      }
    }
    return null;
  }

  File _installeur(NouvelleVersion n) => File(p.join(_dossier.path, 'Tok-${n.version}.exe'));

  @override
  Telechargement telecharger(NouvelleVersion nouvelle) => TelechargementVerifie(
    client: _client,
    adresse: nouvelle.adresse,
    taille: nouvelle.taille,
    empreinte: nouvelle.empreinte,
    partiel: File('${_installeur(nouvelle).path}.partiel'),
    poser: (recu) => recu.rename(_installeur(nouvelle).path),
  );

  @override
  Future<bool> installer(NouvelleVersion nouvelle) async {
    try {
      await Process.start(
        _installeur(nouvelle).path,
        optionsDeLInstalleur,
        mode: ProcessStartMode.detached,
      );
    } on ProcessException {
      return false;
    }
    _quitter();
    return true;
  }
}
