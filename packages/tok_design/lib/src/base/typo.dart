import 'package:flutter/widgets.dart';

import 'tones.dart';

/// Les styles de texte de la marque.
abstract final class Typo {
  static const _titles = 'packages/tok_design/Bricolage Grotesque';
  static const _interface = 'packages/tok_design/Onest';

  static const screenTitleSize = 104.0;
  static const titleSize = 30.0;
  static const figureSize = 44.0;

  static TextStyle title([double size = titleSize, Color tone = Tones.ink]) => TextStyle(
    fontFamily: _titles,
    fontSize: size,
    fontWeight: FontWeight.w800,
    fontVariations: [const FontVariation('wght', 800), FontVariation('opsz', size.clamp(12, 96))],
    height: 0.95,
    leadingDistribution: TextLeadingDistribution.even,
    letterSpacing: -0.035 * size,
    color: tone,
  );

  static TextStyle body([Color tone = Tones.ink]) => _onest(20, 500, 1.45, tone);
  static TextStyle note([Color tone = Tones.softText]) => _onest(16, 500, 1.45, tone);
  static TextStyle loud([Color tone = Tones.ink]) => _onest(16, 600, 1.45, tone);
  static TextStyle heading([Color tone = Tones.ink]) => _onest(18, 600, 1.45, tone);
  static TextStyle action([Color tone = Tones.ink]) => _onest(16, 600, 1.2, tone);

  static TextStyle _onest(double size, double weight, double staffSpace, Color tone) => TextStyle(
    fontFamily: _interface,
    fontSize: size,
    fontWeight: weight == 600 ? FontWeight.w600 : FontWeight.w500,
    fontVariations: [FontVariation('wght', weight)],
    height: staffSpace,
    leadingDistribution: TextLeadingDistribution.even,
    color: tone,
  );
}
