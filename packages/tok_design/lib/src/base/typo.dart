import 'package:flutter/widgets.dart';

import 'tons.dart';

/// Les styles de texte de la marque.
abstract final class Typo {
  static const _titres = 'packages/tok_design/Bricolage Grotesque';
  static const _interface = 'packages/tok_design/Onest';

  static const tailleTitreEcran = 104.0;
  static const tailleTitre = 30.0;
  static const tailleChiffre = 44.0;

  static TextStyle titre([double taille = tailleTitre, Color ton = Tons.encre]) => TextStyle(
    fontFamily: _titres,
    fontSize: taille,
    fontWeight: FontWeight.w800,
    fontVariations: [const FontVariation('wght', 800), FontVariation('opsz', taille.clamp(12, 96))],
    height: 0.95,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.035 * taille,
    color: ton,
  );

  static TextStyle corps([Color ton = Tons.encre]) => _onest(20, 500, 1.45, ton);
  static TextStyle note([Color ton = Tons.texteDoux]) => _onest(16, 500, 1.45, ton);
  static TextStyle fort([Color ton = Tons.encre]) => _onest(16, 600, 1.45, ton);
  static TextStyle intitule([Color ton = Tons.encre]) => _onest(18, 600, 1.45, ton);
  static TextStyle action([Color ton = Tons.encre]) => _onest(16, 600, 1.2, ton);

  static TextStyle _onest(double taille, double graisse, double interligne, Color ton) => TextStyle(
    fontFamily: _interface,
    fontSize: taille,
    fontWeight: graisse == 600 ? FontWeight.w600 : FontWeight.w500,
    fontVariations: [FontVariation('wght', graisse)],
    height: interligne,
    leadingDistribution: TextLeadingDistribution.even,
    color: ton,
  );
}
