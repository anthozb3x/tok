import 'package:flutter/widgets.dart';

import '../base/tons.dart';
import 'disque_dessine.dart';

/// Deux disques et un pont : les lunettes de Tok. [avancee] trace leur monture.
class Lunettes extends StatelessWidget {
  const Lunettes({super.key, this.avancee});

  /// L'avancement d'un téléchargement, de 0 à 1.
  final double? avancee;

  static const _verre = 200.0;
  static const _sillon = [0.3, 0.8, 0.5, 0.9, 0.4, 0.7, 0.6, 1.0, 0.2, 0.75];

  @override
  Widget build(BuildContext context) {
    // Chaque verre montre la moitié de l'avancement.
    Widget verre(double part) => DisqueDessine(
      taille: _verre,
      sillons: [
        [for (final (i, f) in _sillon.indexed) i < part * _sillon.length ? f : 0.0],
        null,
        null,
        null,
      ],
    );
    final t = avancee ?? 1;
    return ExcludeSemantics(
      child: SizedBox(
        width: _verre * 2 + 70,
        height: _verre,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(height: 24, width: 120, color: Tons.encre),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                verre((t * 2).clamp(0, 1).toDouble()),
                verre((t * 2 - 1).clamp(0, 1).toDouble()),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
