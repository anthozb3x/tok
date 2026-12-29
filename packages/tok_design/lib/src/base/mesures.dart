import 'package:flutter/animation.dart';

/// Les mesures partagées par les écrans, en pixels logiques.
abstract final class Mesures {
  static const clavier = 196.0;
  static const toucheNoire = 122.0;
  static const entete = 84.0;
  static const marge = 28.0;
  static const bouton = 46.0;
  static const rayonCarte = 22.0;
  static const partition = 960.0;
  static const pochette = 190.0;
  static const piano = 262.0;

  /// Ce qu'une étiquette occupe au-dessus du clavier : bouton, trait et espaces.
  static const etiquettes = 78.0;

  /// L'air entre le contenu et ce qui l'entoure.
  static const air = 10.0;
}

/// Les durées et les courbes de docs/design/README.md.
abstract final class Mouvements {
  static const page = Duration(milliseconds: 780);
  static const zoom = Duration(milliseconds: 900);
  static const encre = Duration(milliseconds: 600);
  static const touche = Duration(milliseconds: 120);
  static const surbrillance = Duration(milliseconds: 300);
  static const sillon = Duration(milliseconds: 1800);
  static const vague = Duration(milliseconds: 1200);
  static const decalageVague = Duration(milliseconds: 34);

  static const courbePage = Curves.easeInOut;
  static const courbeZoom = Cubic(0.7, 0, 0.2, 1);
  static const courbeTouche = Cubic(0.3, 1.6, 0.5, 1);
  static const courbeSurbrillance = Cubic(0.3, 1.3, 0.6, 1);
}
