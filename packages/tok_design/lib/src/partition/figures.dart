import 'package:flutter/widgets.dart';

import '../base/tons.dart';
import '../base/typo.dart';
import '../commandes/actionnable.dart';

final _noms = {4.0: 'ronde', 2.0: 'blanche', 1.0: 'noire', 0.5: 'croche', 0.25: 'double croche'};

/// « noire », « blanche pointée »… ou la durée si aucune figure ne va.
String nomDeFigure(double duree) {
  final simple = _noms[duree];
  if (simple != null) return simple;
  final pointee = _noms[duree / 1.5];
  return pointee == null ? '${duree.toStringAsFixed(2)} temps' : '$pointee pointée';
}

/// Les symboles de la police Leipzig, celle de Verovio.
enum SymboleMusical {
  cleDeFa(0xE062),
  diese(0xE262),
  silenceRonde(0xE4E3),
  silenceBlanche(0xE4E4),
  silenceNoire(0xE4E5),
  silenceCroche(0xE4E6),
  silenceDouble(0xE4E7);

  const SymboleMusical(this.code);
  final int code;
}

/// Pose un symbole dont la ligne de base est à [ou].
void peindreSymbole(Canvas toile, SymboleMusical symbole, Offset ou, double corps) {
  final texte = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(symbole.code),
      style: TextStyle(
        fontFamily: 'packages/tok_design/Leipzig',
        fontSize: corps,
        color: Tons.encre,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  texte.paint(
    toile,
    ou - Offset(0, texte.computeDistanceToActualBaseline(TextBaseline.alphabetic)),
  );
}

/// Un silence, centré sur la ligne du milieu.
void peindreSilence(Canvas toile, double duree, Offset milieu) {
  final (symbole, decalage) = switch (duree) {
    >= 4 => (SymboleMusical.silenceRonde, -12.0),
    >= 2 => (SymboleMusical.silenceBlanche, 0.0),
    >= 1 => (SymboleMusical.silenceNoire, 0.0),
    >= 0.5 => (SymboleMusical.silenceCroche, 0.0),
    _ => (SymboleMusical.silenceDouble, 0.0),
  };
  peindreSymbole(toile, symbole, milieu + Offset(-6, decalage), 48);
}

/// Une note : sa tête en [tete], sa queue, son crochet et son point.
void peindreFigure(Canvas toile, double duree, Offset tete, Color ton, {bool versLeBas = false}) {
  final trait = Paint()
    ..color = ton
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6
    ..strokeCap = StrokeCap.round;
  toile
    ..save()
    ..translate(tete.dx, tete.dy)
    ..rotate(-0.384);
  final ovale = Rect.fromCenter(center: Offset.zero, width: 17, height: 11.5);
  toile.drawOval(ovale, trait);
  if (duree < 2) toile.drawOval(ovale, Paint()..color = ton);
  toile.restore();
  final simple = _noms.containsKey(duree) ? duree : duree / 1.5;
  if (!_noms.containsKey(duree) && _noms.containsKey(simple)) {
    toile.drawCircle(tete + const Offset(16, -3), 2.4, Paint()..color = ton);
  }
  if (duree >= 4) return;
  final sens = versLeBas ? -1.0 : 1.0;
  final pied = tete + Offset(7.6 * sens, -2 * sens);
  final bout = tete + Offset(7.6 * sens, -38 * sens);
  toile.drawLine(pied, bout, trait);
  for (var c = simple; c <= 0.5; c *= 2) {
    final depart = bout + Offset(0, (0.5 / simple - 0.5 / c) * 9 * sens);
    toile.drawPath(
      Path()
        ..moveTo(depart.dx, depart.dy)
        ..relativeQuadraticBezierTo(1.5, 8 * sens, 7, 12 * sens)
        ..relativeQuadraticBezierTo(3, 5 * sens, 0, 10 * sens),
      trait,
    );
  }
}

/// Un gros bouton pour choisir une durée.
class BoutonDeFigure extends StatelessWidget {
  const BoutonDeFigure({
    super.key,
    required this.duree,
    required this.nom,
    required this.choisie,
    required this.action,
  });

  final double duree;
  final String nom;
  final bool choisie;
  final VoidCallback action;

  @override
  Widget build(BuildContext context) {
    final trait = choisie ? Tons.papier : Tons.encre;
    return SurfaceBouton(
      nom: nom,
      choisie: choisie,
      rayon: 22,
      action: action,
      enfant: Container(
        width: 104,
        height: 118,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: choisie ? Tons.encre : Tons.papier,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          children: [
            Expanded(
              child: CustomPaint(size: const Size(48, 56), painter: _Figure(duree, trait)),
            ),
            Text(nom, style: Typo.action(trait)),
          ],
        ),
      ),
    );
  }
}

class _Figure extends CustomPainter {
  const _Figure(this.duree, this.ton);

  final double duree;
  final Color ton;

  @override
  void paint(Canvas toile, Size taille) =>
      peindreFigure(toile, duree, Offset(taille.width / 2 - 2, taille.height - 12), ton);

  @override
  bool shouldRepaint(_Figure ancien) => ancien.duree != duree || ancien.ton != ton;
}
