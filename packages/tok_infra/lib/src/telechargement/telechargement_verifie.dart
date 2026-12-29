import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:tok_domaine/tok_domaine.dart';

/// Reçoit un fichier, vérifie son empreinte, puis le confie à [poser].
/// Rien ne reste si ça rate.
class TelechargementVerifie implements Telechargement {
  TelechargementVerifie({
    required this._client,
    required this._adresse,
    required this._taille,
    required this._empreinte,
    required this._partiel,
    required this._poser,
  }) {
    fin = _executer();
  }

  final HttpClient _client;
  final String _adresse;
  final int _taille;
  final String _empreinte;
  final File _partiel;
  final Future<void> Function(File recu) _poser;
  final _avancee = StreamController<double>.broadcast();
  bool _annule = false;

  @override
  Stream<double> get avancee => _avancee.stream;
  @override
  late final Future<EchecTelechargement?> fin;
  @override
  void annuler() => _annule = true;

  Future<EchecTelechargement?> _executer() async {
    try {
      await _partiel.parent.create(recursive: true);
      final echec = await _recevoir();
      if (echec != null) return echec;
      final empreinte = await sha256.bind(_partiel.openRead()).first;
      if ('$empreinte' != _empreinte) return EchecTelechargement.abime;
      if (_annule) return EchecTelechargement.annule;
      await _poser(_partiel);
      return null;
    } on SocketException {
      return EchecTelechargement.reseau;
    } on HttpException {
      return EchecTelechargement.reseau;
    } on TlsException {
      return EchecTelechargement.reseau;
    } on TimeoutException {
      return EchecTelechargement.reseau;
    } on FileSystemException {
      return EchecTelechargement.disque;
    } on Exception {
      return EchecTelechargement.abime;
    } finally {
      if (_partiel.existsSync()) _partiel.deleteSync();
      await _avancee.close();
    }
  }

  Future<EchecTelechargement?> _recevoir() async {
    final requete = await _client.getUrl(Uri.parse(_adresse));
    final reponse = await requete.close().timeout(const Duration(seconds: 30));
    if (reponse.statusCode != HttpStatus.ok) return EchecTelechargement.reseau;
    final total = _taille > 0 ? _taille : reponse.contentLength;
    final sortie = _partiel.openWrite();
    var recu = 0;
    try {
      await for (final bloc in reponse.timeout(const Duration(seconds: 60))) {
        if (_annule) return EchecTelechargement.annule;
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
