import 'package:flutter/foundation.dart';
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
    if (!await _reussit('ouvrir la sortie', () => _moteur.ouvrir(voix: voixMax))) {
      return EtatSon.sansSortie;
    }
    _ouvert = true;
    if (!await _reussit('charger la banque', _charger)) return EtatSon.sansBanque;
    _pret = true;
    return EtatSon.pret;
  }

  Future<void> _charger() async {
    for (final nom in Banque.fichiers) {
      final octets = await _assets.load('$dossier/$nom.ogg');
      await _moteur.charger(nom, Uint8List.sublistView(octets));
    }
  }

  /// Une bibliothèque native ou un asset absent lève une erreur, pas une exception :
  /// les deux sont attrapées, mais la cause reste dans le journal de l'app.
  Future<bool> _reussit(String quoi, Future<void> Function() geste) async {
    try {
      await geste();
      return true;
      // ignore: avoid_catches_without_on_clauses
    } catch (e) {
      debugPrint('Son, $quoi : $e');
      return false;
    }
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
  Duration get tampon => _moteur.tampon;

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
