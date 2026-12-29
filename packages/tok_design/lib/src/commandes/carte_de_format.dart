import 'package:flutter/widgets.dart';

import '../base/tons.dart';
import '../base/typo.dart';
import '../ecran/carte_tok.dart';
import 'actionnable.dart';

enum FormatDeFichier { partition, midi, photo }

/// Une façon d'ajouter un morceau : un dessin, un titre et une explication.
class CarteDeFormat extends StatelessWidget {
  const CarteDeFormat({
    super.key,
    required this.format,
    required this.titre,
    required this.aide,
    required this.action,
  });

  final FormatDeFichier format;
  final String titre;
  final String aide;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$titre. $aide',
    excludeSemantics: true,
    onTap: action,
    child: Actionnable(
      action: action,
      rayon: 22,
      ressort: false,
      enfant: CarteTok(
        largeur: 330,
        contenu: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(size: const Size.square(96), painter: _Format(format)),
            const SizedBox(height: 40),
            Text(titre, style: Typo.titre(32)),
            Text(aide, style: Typo.note()),
          ],
        ),
      ),
    ),
  );
}

class _Format extends CustomPainter {
  const _Format(this.format);

  final FormatDeFichier format;

  static final _encre = Paint()..color = Tons.encre;
  static final _clair = Paint()..color = Tons.papierClair;

  @override
  void paint(Canvas toile, Size taille) => switch (format) {
    FormatDeFichier.partition => _partition(toile),
    FormatDeFichier.midi => _midi(toile),
    FormatDeFichier.photo => _photo(toile),
  };

  void _partition(Canvas toile) {
    for (final y in [30.0, 44.0, 58.0, 72.0]) {
      toile.drawRect(Rect.fromLTRB(8, y - 2, 88, y + 2), _encre);
    }
    toile.save();
    toile.translate(38, 66);
    toile.rotate(-0.384);
    toile.drawOval(Rect.fromCenter(center: Offset.zero, width: 28, height: 20), _encre);
    toile.restore();
    toile.drawRRect(RRect.fromLTRBR(47, 11, 53, 65, const Radius.circular(3)), _encre);
  }

  void _midi(Canvas toile) {
    toile.drawCircle(const Offset(48, 48), 40, _encre);
    for (final (x, y) in [(22.0, 50.0), (29.0, 31.0), (48.0, 23.0), (67.0, 31.0), (74.0, 50.0)]) {
      toile.drawCircle(Offset(x, y), 5.4, _clair);
    }
  }

  void _photo(Canvas toile) {
    toile.drawRRect(RRect.fromLTRBR(6, 24, 90, 84, const Radius.circular(16)), _encre);
    toile.drawRRect(RRect.fromLTRBR(32, 12, 64, 34, const Radius.circular(8)), _encre);
    toile.drawCircle(const Offset(48, 54), 18, _clair);
    toile.drawCircle(const Offset(48, 54), 9, _encre);
  }

  @override
  bool shouldRepaint(_Format ancien) => ancien.format != format;
}
