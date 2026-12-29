import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../base/hachures.dart';
import '../base/mesures.dart';
import '../base/tons.dart';
import '../base/typo.dart';

enum EtatTouche { normale, aJouer, fausse, eteinte }

/// Le fond derrière les touches.
Color litDuClavier(BuildContext context) =>
    Encrage.estInverse(context) ? Tons.encre : Tons.litClavier;

/// Une touche. Enfoncée, elle descend de 6 px.
class ToucheDessinee extends StatelessWidget {
  const ToucheDessinee({
    super.key,
    required this.noire,
    required this.etat,
    required this.enfoncee,
    this.nom,
  });

  final bool noire;
  final EtatTouche etat;
  final bool enfoncee;
  final String? nom;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: enfoncee ? 6 : 0),
    duration: dureeSelon(context, Mouvements.touche),
    curve: Mouvements.courbeTouche,
    builder: (context, descente, enfant) =>
        Transform.translate(offset: Offset(0, descente), child: enfant),
    child: CustomPaint(
      painter: _Touche(
        noire: noire,
        etat: etat,
        enfoncee: enfoncee,
        contour: Encrage.estInverse(context) ? Tons.papierClair : Tons.litClavier,
      ),
      child: nom == null
          ? null
          : Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: noire ? 18 : 24),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    nom!,
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: Typo.action(
                      noire || etat == EtatTouche.aJouer ? Tons.papier : Tons.encre,
                    ),
                  ),
                ),
              ),
            ),
    ),
  );
}

class _Touche extends CustomPainter {
  const _Touche({
    required this.noire,
    required this.etat,
    required this.enfoncee,
    required this.contour,
  });

  final bool noire;
  final EtatTouche etat;
  final bool enfoncee;
  final Color contour;

  @override
  void paint(Canvas toile, Size taille) => noire ? _noire(toile, taille) : _blanche(toile, taille);

  void _blanche(Canvas toile, Size taille) {
    final forme = _forme(Rect.fromLTRB(1.5, 0, taille.width - 1.5, taille.height - 8), 12);
    if (etat == EtatTouche.fausse) return peindreHachures(toile, forme);
    final ton = switch (etat) {
      EtatTouche.aJouer => Tons.encre,
      EtatTouche.eteinte => Tons.toucheEteinte,
      _ => enfoncee ? Tons.papierSombre : Tons.papierClair,
    };
    toile.drawPath(forme, Paint()..color = ton);
  }

  void _noire(Canvas toile, Size taille) {
    final zone = Offset.zero & taille;
    toile.drawPath(_forme(zone.inflate(3), taille.width / 2 + 3), Paint()..color = contour);
    final forme = _forme(zone, taille.width / 2);
    if (etat == EtatTouche.fausse) return peindreHachures(toile, forme, epaisseur: 4, pas: 9);
    toile.drawPath(forme, Paint()..color = Tons.encre);
    // Une touche noire est déjà pleine : un point clair dit « joue-moi ».
    if (etat == EtatTouche.aJouer) {
      toile.drawCircle(
        Offset(taille.width / 2, taille.height * 0.62),
        taille.width * 0.24,
        Paint()..color = Tons.papierClair,
      );
    }
  }

  Path _forme(Rect zone, double rayon) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        zone,
        bottomLeft: Radius.circular(rayon),
        bottomRight: Radius.circular(rayon),
      ),
    );

  @override
  bool shouldRepaint(_Touche ancien) =>
      ancien.etat != etat || ancien.enfoncee != enfoncee || ancien.contour != contour;
}
