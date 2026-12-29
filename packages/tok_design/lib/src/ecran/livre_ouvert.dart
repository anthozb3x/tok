import 'dart:math';

import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../base/mesures.dart';
import '../base/tons.dart';

/// Un livre ouvert. Quand [numero] change, une page tourne autour de la reliure.
class LivreOuvert extends StatefulWidget {
  const LivreOuvert({super.key, required this.gauche, required this.droite, this.numero = 0});

  final Widget gauche;
  final Widget droite;
  final int numero;

  static const page = Size(459, 340);

  @override
  State<LivreOuvert> createState() => _LivreOuvertState();
}

class _LivreOuvertState extends State<LivreOuvert> with SingleTickerProviderStateMixin {
  late final _tour = AnimationController(vsync: this, value: 1);
  LivreOuvert? _ancien;

  @override
  void didUpdateWidget(LivreOuvert ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.numero == widget.numero) return;
    _ancien = ancien;
    _tour
      ..duration = dureeSelon(context, Mouvements.page)
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _tour.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Tons.encre,
      borderRadius: BorderRadius.circular(26),
      border: Encrage.estInverse(context)
          ? Border.all(color: Tons.papier, width: 3, strokeAlign: BorderSide.strokeAlignOutside)
          : null,
    ),
    child: Encrage(
      inverse: false,
      child: AnimatedBuilder(animation: _tour, builder: (_, _) => _pages()),
    ),
  );

  Widget _pages() {
    final nouvelle = _Page(enfant: widget.gauche, gauche: true);
    final suite = _Page(enfant: widget.droite, gauche: false);
    final ancien = _ancien;
    if (ancien == null || !_tour.isAnimating) return _cote(nouvelle, suite);

    final avance = widget.numero > ancien.numero;
    final t = Mouvements.courbePage.transform(_tour.value);
    final vieille = _Page(enfant: ancien.gauche, gauche: true);
    final vieilleSuite = _Page(enfant: ancien.droite, gauche: false);
    // La page qui tourne montre l'ancien recto, puis le nouveau verso.
    final surDroite = avance ? t < 0.5 : t >= 0.5;
    final angle = pi * (t < 0.5 ? t : 1 - t);
    final volante = surDroite ? (avance ? vieilleSuite : suite) : (avance ? nouvelle : vieille);
    return Stack(
      children: [
        _cote(avance ? vieille : nouvelle, avance ? suite : vieilleSuite),
        Positioned(
          left: surDroite ? LivreOuvert.page.width + 2 : 0,
          child: Transform(
            alignment: surDroite ? Alignment.centerLeft : Alignment.centerRight,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0008)
              ..rotateY(surDroite ? angle : -angle),
            child: volante,
          ),
        ),
      ],
    );
  }

  Widget _cote(Widget gauche, Widget droite) =>
      Row(mainAxisSize: MainAxisSize.min, spacing: 2, children: [gauche, droite]);
}

class _Page extends StatelessWidget {
  const _Page({required this.enfant, required this.gauche});

  final Widget enfant;
  final bool gauche;

  @override
  Widget build(BuildContext context) {
    final (dehors, reliure) = (const Radius.circular(17), const Radius.circular(4));
    return Container(
      width: LivreOuvert.page.width,
      height: LivreOuvert.page.height,
      padding: gauche
          ? const EdgeInsets.symmetric(horizontal: 36, vertical: 32)
          : const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Tons.papierClair,
        borderRadius: BorderRadius.horizontal(
          left: gauche ? dehors : reliure,
          right: gauche ? reliure : dehors,
        ),
      ),
      child: enfant,
    );
  }
}
