import 'dart:math';

import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../base/mesures.dart';
import '../base/tons.dart';

/// Les intensités d'une prise gravée, de 0 à 1, dans l'ordre des notes.
typedef Sillon = List<double>;

/// Un disque : un emplacement par passage, et une trace dans ceux qui sont gravés.
class DisqueDessine extends StatelessWidget {
  const DisqueDessine({
    super.key,
    required this.sillons,
    this.taille = 204,
    this.dernier,
    this.trace = false,
    this.contour = false,
  });

  /// Un sillon par emplacement, ou `null` s'il n'est pas gravé.
  final List<Sillon?> sillons;
  final double taille;

  /// L'emplacement mis en avant : le dernier gravé.
  final int? dernier;

  /// Le sillon [dernier] se trace en un tour.
  final bool trace;

  /// Un anneau de papier, pour l'écran en encre.
  final bool contour;

  @override
  Widget build(BuildContext context) {
    final graves = sillons.nonNulls.length;
    return Semantics(
      image: true,
      label:
          'Disque, $graves ${graves > 1 ? 'passages gravés' : 'passage gravé'} sur ${sillons.length}',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: trace ? 0 : 1, end: 1),
        duration: dureeSelon(context, trace ? Mouvements.sillon : Duration.zero),
        builder: (_, avancee, _) => CustomPaint(
          size: Size.square(taille),
          painter: _Disque(sillons, dernier, avancee, contour),
        ),
      ),
    );
  }
}

class _Disque extends CustomPainter {
  const _Disque(this.sillons, this.dernier, this.avancee, this.contour);

  static const _points = 300;
  static const _bord = 103.0;
  static const _centre = 39.0;

  final List<Sillon?> sillons;
  final int? dernier;
  final double avancee;
  final bool contour;

  @override
  void paint(Canvas toile, Size taille) {
    toile.scale(taille.width / 220);
    toile.translate(110, 110);
    final encre = Paint()..color = Tons.encre;
    final papier = Paint()..color = Tons.papier;
    if (contour) toile.drawCircle(Offset.zero, 110.5, papier);
    toile.drawCircle(Offset.zero, 108, encre);
    final pas = (_bord - _centre) / max(1, sillons.length);
    final vide = _trait(Tons.sillon, 1);
    for (var i = 0; i <= sillons.length; i++) {
      toile.drawCircle(Offset.zero, _bord - i * pas, vide);
    }
    final avant = dernier ?? sillons.lastIndexWhere((s) => s != null);
    for (final (i, sillon) in sillons.indexed) {
      if (sillon == null || sillon.isEmpty) continue;
      final tour = i == avant ? avancee : 1.0;
      toile.drawPath(
        _tracer(sillon, _bord - (i + 0.5) * pas, min(5.6, pas * 0.35), tour),
        i == avant ? _trait(Tons.papier, 2.2) : _trait(Tons.portee, 1.3),
      );
    }
    toile.drawCircle(Offset.zero, 33, papier);
    toile.rotate(38 * pi / 180);
    toile.drawOval(const Rect.fromLTRB(-6, -14, 6, 14), encre);
  }

  Paint _trait(Color ton, double epaisseur) => Paint()
    ..color = ton
    ..style = PaintingStyle.stroke
    ..strokeWidth = epaisseur;

  /// Une dent sur deux part vers l'extérieur, d'autant plus loin que la note est forte.
  Path _tracer(Sillon sillon, double rayon, double amplitude, double tour) {
    final points = <Offset>[];
    for (var i = 0; i < _points * tour; i++) {
      final angle = i / _points * 2 * pi - pi / 2;
      final force = sillon[i * sillon.length ~/ _points].clamp(0.0, 1.0);
      final grain = 0.55 + 0.45 * sin(i * 1.7);
      final r = rayon + (i.isEven ? -1 : 1) * amplitude * (0.25 + 0.75 * force) * grain;
      points.add(Offset(r * cos(angle), r * sin(angle)));
    }
    return Path()..addPolygon(points, tour >= 1);
  }

  @override
  bool shouldRepaint(_Disque ancien) =>
      ancien.sillons != sillons ||
      ancien.dernier != dernier ||
      ancien.avancee != avancee ||
      ancien.contour != contour;
}
