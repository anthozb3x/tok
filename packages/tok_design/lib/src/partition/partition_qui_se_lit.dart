import 'package:flutter/widgets.dart';

import '../base/chemin_svg.dart';
import '../base/encrage.dart';
import '../base/formes.g.dart';
import '../base/mesures.dart';
import '../base/tons.dart';
import '../dessins/piano_qui_marche.dart';

/// L'avancement d'une lecture : les notes s'encrent et le piano marche au-dessus.
class PartitionQuiSeLit extends StatelessWidget {
  const PartitionQuiSeLit({super.key, required this.avancee, required this.description});

  /// De 0 à 1.
  final double avancee;
  final String description;

  static const _largeur = 1260.0;
  static const _hauteur = 112.0;
  static const _piano = 210.0;

  @override
  Widget build(BuildContext context) => Semantics(
    label: description,
    value: '${(avancee * 100).round()} %',
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: avancee),
      duration: dureeSelon(context, Mouvements.surbrillance),
      builder: (_, t, _) => SizedBox(
        width: _largeur,
        height: _hauteur + _piano * 0.76 + 10,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              bottom: 0,
              child: CustomPaint(size: const Size(_largeur, _hauteur), painter: _Lecture(t)),
            ),
            Positioned(
              // Les pieds du piano sont au premier tiers de son dessin.
              left: _Lecture.debut + t * (_largeur - _Lecture.debut) - _piano * 0.42,
              bottom: _hauteur - 20,
              child: const PianoQuiMarche(pose: Pose.marche, tempo: 90, taille: _piano),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Lecture extends CustomPainter {
  const _Lecture(this.avancee);

  static const debut = 62.0;
  static const _haut = 34.0;
  static const _bas = _haut + 48;
  static const _notes = 32;
  static const _degres = [2, 4, 3, 1];
  static final _cle = lireCheminSvg(cheminCle);

  final double avancee;

  @override
  void paint(Canvas toile, Size taille) {
    final portee = Paint()
      ..color = Tons.portee
      ..strokeWidth = 1.2;
    for (var y = _haut; y <= _bas; y += 12) {
      toile.drawLine(Offset(0, y), Offset(taille.width, y), portee);
    }
    final mesure = (taille.width - debut) / 8;
    toile.drawLine(const Offset(0, _haut), const Offset(0, _bas), portee);
    for (var m = 1; m <= 8; m++) {
      final x = debut + m * mesure;
      toile.drawLine(Offset(x, _haut), Offset(x, _bas), portee);
    }
    toile.save();
    toile.translate(8, _haut - 15);
    toile.scale(0.82);
    toile.drawPath(_cle, Paint()..color = Tons.encre);
    toile.restore();
    for (var n = 0; n < _notes; n++) {
      _note(toile, debut + 22 + (n ~/ 4) * mesure + n % 4 * (mesure - 22) / 4, n);
    }
  }

  void _note(Canvas toile, double x, int rang) {
    final encre = Paint()..color = rang < avancee * _notes ? Tons.encre : Tons.papierSombre;
    final y = _bas - (_degres[rang % 4] - 2) * 6;
    toile.drawLine(Offset(x + 7, y), Offset(x + 7, y - 38), encre..strokeWidth = 2);
    toile.save();
    toile.translate(x, y);
    toile.rotate(-0.384);
    toile.drawOval(Rect.fromCenter(center: Offset.zero, width: 16, height: 11.5), encre);
    toile.restore();
  }

  @override
  bool shouldRepaint(_Lecture ancien) => ancien.avancee != avancee;
}
