import 'dart:math';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../base/mesures.dart';
import '../dessins/disque_dessine.dart';
import '../dessins/pochette.dart';
import 'actionnable.dart';

typedef PochetteRangee = ({String titre, FormePochette forme, List<Sillon?> sillons});

/// Les pochettes côte à côte. Le disque de celle qui est choisie dépasse.
/// Seules celles qu'on voit existent : le bac peut en contenir des centaines.
class BacDeDisques extends StatefulWidget {
  const BacDeDisques({
    super.key,
    required this.nombre,
    required this.pochette,
    required this.choisi,
    required this.onChoix,
  });

  final int nombre;
  final PochetteRangee Function(int rang) pochette;
  final int choisi;

  /// Appelé avec le rang touché, même s'il est déjà choisi.
  final ValueChanged<int> onChoix;

  static const visibles = 5;

  @override
  State<BacDeDisques> createState() => _BacDeDisquesState();
}

class _BacDeDisquesState extends State<BacDeDisques> {
  static const _espace = 22.0;
  static const _pas = Mesures.pochette + _espace;
  static const _depasse = 62.0;

  late final _defilement = ScrollController(initialScrollOffset: _cible);

  /// La pochette choisie au milieu, sauf aux deux bouts.
  double get _cible =>
      (widget.choisi - BacDeDisques.visibles ~/ 2).clamp(
        0,
        max(0, widget.nombre - BacDeDisques.visibles),
      ) *
      _pas;

  @override
  void didUpdateWidget(BacDeDisques ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.choisi == widget.choisi && ancien.nombre == widget.nombre) return;
    if (!_defilement.hasClients) return;
    final duree = dureeSelon(context, Mouvements.surbrillance);
    if (duree == Duration.zero) return _defilement.jumpTo(_cible);
    _defilement.animateTo(_cible, duration: duree, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _defilement.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: Mesures.pochette + _depasse + 16,
    width: min(widget.nombre, BacDeDisques.visibles) * _pas - _espace + 16,
    child: ScrollConfiguration(
      behavior: const _AvecLaSouris(),
      child: ListView.builder(
        controller: _defilement,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemExtent: _pas,
        itemCount: widget.nombre,
        itemBuilder: (_, rang) => Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Rangee(
              rangee: widget.pochette(rang),
              choisie: rang == widget.choisi,
              action: () => widget.onChoix(rang),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Rangee extends StatelessWidget {
  const _Rangee({required this.rangee, required this.choisie, required this.action});

  final PochetteRangee rangee;
  final bool choisie;
  final VoidCallback action;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: choisie,
    label: rangee.titre,
    excludeSemantics: true,
    onTap: action,
    child: Actionnable(
      action: action,
      rayon: 8,
      ressort: false,
      enfant: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedPositioned(
            duration: dureeSelon(context, Mouvements.surbrillance),
            curve: Mouvements.courbeSurbrillance,
            left: 5,
            top: choisie ? -60 : 5,
            child: DisqueDessine(sillons: rangee.sillons, taille: 180),
          ),
          Pochette(forme: rangee.forme),
        ],
      ),
    ),
  );
}

class _AvecLaSouris extends ScrollBehavior {
  const _AvecLaSouris();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) => child;
}
