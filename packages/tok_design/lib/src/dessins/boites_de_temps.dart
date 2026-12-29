import 'dart:math';

import 'package:flutter/widgets.dart';

import '../base/tons.dart';

/// Une boîte par temps de la mesure, remplie par ce qui a été lu.
class BoitesDeTemps extends StatelessWidget {
  const BoitesDeTemps({super.key, required this.trouves, required this.attendus});

  final double trouves;
  final double attendus;

  static const _cote = 56.0;
  static const _espace = 10.0;

  @override
  Widget build(BuildContext context) {
    // Au-delà de huit, elles rétrécissent plutôt que de sortir de la carte.
    final nombre = max(attendus, trouves).ceil().clamp(1, 24);
    final echelle = min(1.0, 8 / nombre);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size((nombre * (_cote + _espace) - _espace) * echelle, _cote * echelle),
        painter: _Boites(trouves, nombre, echelle),
      ),
    );
  }
}

class _Boites extends CustomPainter {
  const _Boites(this.trouves, this.nombre, this.echelle);

  final double trouves;
  final int nombre;
  final double echelle;

  @override
  void paint(Canvas toile, Size taille) {
    toile.scale(echelle);
    final encre = Paint()..color = Tons.encre;
    final contour = Paint()
      ..color = Tons.encre
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    for (var i = 0; i < nombre; i++) {
      const pas = BoitesDeTemps._cote + BoitesDeTemps._espace;
      final boite = Rect.fromLTWH(i * pas, 0, BoitesDeTemps._cote, BoitesDeTemps._cote);
      final forme = RRect.fromRectAndRadius(boite.deflate(2), const Radius.circular(13));
      final part = (trouves - i).clamp(0.0, 1.0);
      toile
        ..save()
        ..clipRRect(forme)
        ..drawRect(Rect.fromLTWH(boite.left, 0, boite.width * part, boite.height), encre)
        ..restore()
        ..drawRRect(forme, contour);
    }
  }

  @override
  bool shouldRepaint(_Boites ancien) => ancien.trouves != trouves || ancien.nombre != nombre;
}
