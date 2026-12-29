import 'dart:math';

import 'package:meta/meta.dart';
import 'package:tok_domaine/tok_domaine.dart';

/// Un son enregistré, et comment le jouer pour obtenir une note.
@immutable
class Echantillon {
  const Echantillon(this.fichier, this.vitesse, this.volume);
  final String fichier;

  /// Un son lu plus vite est plus aigu.
  final double vitesse;
  final double volume;
}

/// La banque fabriquée par `outils/sons.py` : une note sur trois, quatre niveaux de force.
abstract final class Banque {
  static const _grave = 21;
  static const _aigu = 108;
  static const _ecart = 3;
  static const _couches = 4;

  static const premierTemps = 'tic';
  static const autreTemps = 'tac';

  static final fichiers = [
    for (var midi = _grave; midi <= _aigu; midi += _ecart)
      for (var couche = 1; couche <= _couches; couche++) '${midi}_$couche',
    premierTemps,
    autreTemps,
  ];

  /// La note enregistrée la plus proche, à la bonne force.
  static Echantillon choisir(Hauteur hauteur, Force force) {
    final rang = ((hauteur.midi - _grave) / _ecart).round().clamp(0, (_aigu - _grave) ~/ _ecart);
    final midi = _grave + rang * _ecart;
    final couche = (force.valeur * _couches).ceil().clamp(1, _couches);
    // Dans une couche, le volume continue de suivre la force.
    final dansLaCouche = (force.valeur * _couches - (couche - 1)).clamp(0.0, 1.0);
    return Echantillon(
      '${midi}_$couche',
      pow(2, (hauteur.midi - midi) / 12).toDouble(),
      0.7 + 0.3 * dansLaCouche,
    );
  }
}
