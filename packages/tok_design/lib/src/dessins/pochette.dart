import 'package:flutter/widgets.dart';

import '../base/chemin_svg.dart';
import '../base/formes.g.dart';
import '../base/mesures.dart';
import '../base/tons.dart';
import '../commandes/actionnable.dart';
import 'forme_peinte.dart';

enum FormePochette { soleil, rondes, lune, arpege, oeil, valse }

class Pochette extends StatelessWidget {
  const Pochette({super.key, required this.forme, this.taille = Mesures.pochette});

  final FormePochette forme;
  final double taille;

  static final _chemins = <FormePochette, Path>{};

  @override
  Widget build(BuildContext context) {
    final dessin = cheminsPochettes[forme.name]!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: CustomPaint(
        size: Size.square(taille),
        painter: FormePeinte(
          chemin: _chemins[forme] ??= lireCheminSvg(
            dessin.chemin,
            remplissage: PathFillType.evenOdd,
          ),
          boite: const Rect.fromLTWH(0, 0, 190, 190),
          ton: dessin.trait,
          fond: dessin.fond,
        ),
      ),
    );
  }
}

/// La place noire avec un « + », pour ajouter un morceau.
class PochetteAAjouter extends StatelessWidget {
  const PochetteAAjouter({super.key, required this.action});

  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Ajouter un morceau',
    onTap: action,
    child: Actionnable(
      action: action,
      rayon: 8,
      enfant: const CustomPaint(size: Size.square(Mesures.pochette), painter: _Plus()),
    ),
  );
}

class _Plus extends CustomPainter {
  const _Plus();

  @override
  void paint(Canvas toile, Size taille) {
    toile.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & taille, const Radius.circular(8)),
      Paint()..color = Tons.encre,
    );
    final trait = Paint()
      ..color = Tons.papier
      ..strokeWidth = 18
      ..strokeCap = StrokeCap.round;
    toile.drawLine(const Offset(95, 58), const Offset(95, 132), trait);
    toile.drawLine(const Offset(58, 95), const Offset(132, 95), trait);
  }

  @override
  bool shouldRepaint(_Plus ancien) => false;
}
