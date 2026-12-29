import 'package:flutter/services.dart';
import 'package:tok_domaine/tok_domaine.dart';

import 'banque.dart';
import 'moteur_audio.dart';

/// Le piano à queue de Tok. Sans carte son ou sans banque, il se tait.
class Piano implements SortieSon {
  Piano({MoteurAudio? moteur, this.dossier = 'assets/sons', AssetBundle? assets})
    : _moteur = moteur ?? MoteurSoloud(),
      _assets = assets ?? rootBundle;

  static const voixMax = 64;
  static const fondu = Duration(milliseconds: 180);

  final MoteurAudio _moteur;
  final AssetBundle _assets;
  final String dossier;
  bool _ouvert = false;
  bool _pret = false;

  @override
  Future<EtatSon> preparer() async {
    try {
      await _moteur.ouvrir(voix: voixMax);
      _ouvert = true;
    } on Exception {
      return EtatSon.sansSortie;
      // Une bibliothèque native absente lève une erreur, pas une exception.
      // ignore: avoid_catching_errors
    } on Error {
      return EtatSon.sansSortie;
    }
    try {
      for (final nom in Banque.fichiers) {
        final octets = await _assets.load('$dossier/$nom.ogg');
        await _moteur.charger(nom, Uint8List.sublistView(octets));
      }
      // Un asset absent lève une FlutterError.
      // ignore: avoid_catching_errors
    } on Error {
      return EtatSon.sansBanque;
    } on Exception {
      return EtatSon.sansBanque;
    }
    _pret = true;
    return EtatSon.pret;
  }

  @override
  Voix? jouer(Hauteur hauteur, Force force) {
    if (!_pret) return null;
    final son = Banque.choisir(hauteur, force);
    return Voix(_moteur.jouer(son.fichier, volume: son.volume, vitesse: son.vitesse));
  }

  @override
  void relacher(Voix voix) {
    if (_pret) _moteur.eteindre(voix.id, fondu);
  }

  @override
  void battre({required bool premier}) {
    if (_pret) _moteur.jouer(premier ? Banque.premierTemps : Banque.autreTemps, volume: 0.5);
  }

  @override
  void regler(double volume) {
    if (_ouvert) _moteur.regler(volume.clamp(0, 1).toDouble());
  }

  @override
  List<String> get sorties {
    try {
      return _ouvert ? _moteur.sorties : const [];
    } on Exception {
      return const [];
    }
  }

  @override
  Future<void> choisirSortie(String? nom) async {
    if (!_ouvert) return;
    try {
      await _moteur.choisirSortie(nom);
    } on Exception {
      // La sortie a disparu entre-temps : on garde celle qui marche.
    }
  }

  @override
  Future<void> fermer() async {
    if (_ouvert) await _moteur.fermer();
    _ouvert = _pret = false;
  }
}
