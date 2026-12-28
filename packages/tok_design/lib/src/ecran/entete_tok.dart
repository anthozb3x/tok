import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../base/mesures.dart';
import '../base/tons.dart';
import '../commandes/bouton_tok.dart';
import '../dessins/logo_tok.dart';
import 'ambiance.dart';

/// Le haut de l'écran : logo, navigation, tempo et état du clavier.
class EnteteTok extends StatelessWidget {
  const EnteteTok({
    super.key,
    this.onglet,
    this.etatClavier,
    this.tempo,
    this.onTempo,
    this.navigation = true,
  });

  final Onglet? onglet;

  /// Par défaut, celui de l'[Ambiance].
  final EtatClavier? etatClavier;

  /// En pour cent du tempo du morceau.
  final int? tempo;
  final VoidCallback? onTempo;
  final bool navigation;

  static const _noms = {
    Onglet.morceau: 'Morceau',
    Onglet.repertoire: 'Répertoire',
    Onglet.progres: 'Progrès',
  };

  @override
  Widget build(BuildContext context) {
    final ambiance = Ambiance.de(context);
    final clavier = etatClavier ?? ambiance.etatClavier;
    VoidCallback? aller(Onglet o) => ambiance.onAller == null ? null : () => ambiance.onAller!(o);
    StyleBouton style(Onglet o) => o == onglet ? StyleBouton.plein : StyleBouton.simple;
    return Container(
      height: Mesures.entete,
      padding: const EdgeInsets.symmetric(horizontal: Mesures.marge),
      child: Row(
        children: [
          const Expanded(
            child: Align(alignment: Alignment.centerLeft, child: LogoTok()),
          ),
          if (navigation)
            for (final MapEntry(key: o, value: nom) in _noms.entries)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: BoutonTok(nom, style: style(o), action: aller(o)),
              ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(
                spacing: 6,
                children: [
                  if (tempo != null)
                    BoutonTok('Tempo $tempo %', apres: const _Molette(), action: onTempo),
                  if (navigation)
                    BoutonTok.rond(
                      'Réglages',
                      icone: const _IconeReglages(),
                      style: style(Onglet.reglages),
                      action: aller(Onglet.reglages),
                    ),
                  BoutonTok(
                    clavier.texte,
                    style: StyleBouton.clair,
                    avant: _Voyant(allume: clavier != EtatClavier.aucun),
                    action: ambiance.onClavier,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Voyant extends StatelessWidget {
  const _Voyant({required this.allume});

  final bool allume;

  @override
  Widget build(BuildContext context) => Container(
    width: 11,
    height: 11,
    decoration: BoxDecoration(
      color: allume ? Tons.encre : null,
      border: Border.all(color: Tons.encre, width: 2),
      shape: BoxShape.circle,
    ),
  );
}

class _Molette extends StatelessWidget {
  const _Molette();

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -0.436,
    child: Container(
      width: 26,
      height: 26,
      padding: const EdgeInsets.only(top: 3),
      alignment: Alignment.topCenter,
      decoration: BoxDecoration(color: Encrage.trait(context), shape: BoxShape.circle),
      child: Container(
        width: 4,
        height: 9,
        decoration: BoxDecoration(
          color: Encrage.fond(context),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    ),
  );
}

class _IconeReglages extends StatelessWidget {
  const _IconeReglages();

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size.square(22),
    painter: _Potentiometres(IconTheme.of(context).color ?? Tons.encre),
  );
}

class _Potentiometres extends CustomPainter {
  const _Potentiometres(this.ton);

  final Color ton;

  @override
  void paint(Canvas toile, Size taille) {
    toile.scale(taille.width / 24);
    final trait = Paint()
      ..color = ton
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    void ligne(double de, double a, double y) => toile.drawLine(Offset(de, y), Offset(a, y), trait);
    ligne(3, 11, 7);
    ligne(19, 21, 7);
    ligne(3, 5, 17);
    ligne(13, 21, 17);
    toile.drawCircle(const Offset(15, 7), 3.4, trait);
    toile.drawCircle(const Offset(9, 17), 3.4, trait);
  }

  @override
  bool shouldRepaint(_Potentiometres ancien) => ancien.ton != ton;
}
