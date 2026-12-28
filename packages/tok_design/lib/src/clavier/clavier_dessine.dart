import 'dart:math';

import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../base/mesures.dart';
import 'geometrie_clavier.dart';
import 'touche_dessinee.dart';

/// Le clavier en bas de l'écran. Changer de [plage] zoome.
class ClavierDessine extends StatefulWidget {
  const ClavierDessine({
    super.key,
    this.plage = PlageDeTouches.complete,
    this.etats = const {},
    this.enfoncees = const {},
    this.noms = const {},
    this.eteint = false,
    this.vague = false,
    this.onAppui,
    this.onRelache,
  });

  final PlageDeTouches plage;
  final Map<int, EtatTouche> etats;
  final Set<int> enfoncees;
  final Map<int, String> noms;
  final bool eteint;

  /// Une vague parcourt les touches, après une prise gravée.
  final bool vague;
  final ValueChanged<int>? onAppui;
  final ValueChanged<int>? onRelache;

  @override
  State<ClavierDessine> createState() => _ClavierDessineState();
}

class _ClavierDessineState extends State<ClavierDessine> with TickerProviderStateMixin {
  late final _zoom = AnimationController(vsync: this, value: 1);
  late final _vague = AnimationController(
    vsync: this,
    duration: Mouvements.vague + Mouvements.decalageVague * widget.plage.nombre,
  );
  late PlageDeTouches _depuis = widget.plage;
  final _doigts = <int, int>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lancerVague();
  }

  @override
  void didUpdateWidget(ClavierDessine ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.plage != widget.plage) {
      _depuis = ancien.plage;
      _zoom.duration = dureeSelon(context, Mouvements.zoom);
      _zoom.forward(from: 0);
    }
    if (!ancien.vague) _lancerVague();
  }

  void _lancerVague() {
    final anime = dureeSelon(context, Mouvements.vague) > Duration.zero;
    if (widget.vague && anime && _vague.isDismissed) _vague.forward();
  }

  @override
  void dispose() {
    _zoom.dispose();
    _vague.dispose();
    super.dispose();
  }

  GeometrieClavier _geometrie(double largeur) {
    final t = Mouvements.courbeZoom.transform(_zoom.value);
    double entre(int a, int b) => a + (b - a) * t;
    return GeometrieClavier(
      entre(rangBlanc(_depuis.premiere), rangBlanc(widget.plage.premiere)),
      entre(_depuis.nombre, widget.plage.nombre),
      largeur,
    );
  }

  double _montee(int midi) {
    if (!_vague.isAnimating) return 0;
    final rang = rangBlanc(midi) - rangBlanc(widget.plage.premiere);
    final ms = _vague.value * _vague.duration!.inMilliseconds;
    final t = (ms - rang * Mouvements.decalageVague.inMilliseconds) / 1200;
    return t <= 0 || t >= 1 ? 0 : -14 * sin(pi * Curves.easeInOut.transform(t));
  }

  void _appuyer(PointerDownEvent e, GeometrieClavier geometrie) {
    final midi = geometrie.toucheSous(e.localPosition, Mesures.toucheNoire);
    _doigts[e.pointer] = midi;
    widget.onAppui?.call(midi);
  }

  void _relacher(PointerEvent e) {
    final midi = _doigts.remove(e.pointer);
    if (midi != null) widget.onRelache?.call(midi);
  }

  Widget _touche(int midi, GeometrieClavier geometrie) => Positioned(
    key: ValueKey(midi),
    left: geometrie.gauche(midi),
    width: geometrie.largeurDe(midi),
    top: _montee(midi),
    height: estToucheNoire(midi) ? Mesures.toucheNoire : Mesures.clavier,
    child: ToucheDessinee(
      noire: estToucheNoire(midi),
      etat: widget.eteint ? EtatTouche.eteinte : widget.etats[midi] ?? EtatTouche.normale,
      enfoncee: widget.enfoncees.contains(midi),
      nom: widget.noms[midi],
    ),
  );

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, contraintes) => AnimatedBuilder(
        animation: Listenable.merge([_zoom, _vague]),
        builder: (context, _) {
          final geometrie = _geometrie(contraintes.maxWidth);
          final debut = geometrie.debut.floor();
          final fin = (geometrie.debut + geometrie.nombre).ceil() - 1;
          final touches = [for (var m = toucheBlanche(debut); m <= toucheBlanche(fin); m++) m];
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) => _appuyer(e, geometrie),
            onPointerUp: _relacher,
            onPointerCancel: _relacher,
            child: ColoredBox(
              color: litDuClavier(context),
              child: SizedBox(
                height: Mesures.clavier,
                width: double.infinity,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (final m in touches)
                      if (!estToucheNoire(m)) _touche(m, geometrie),
                    for (final m in touches)
                      if (estToucheNoire(m)) _touche(m, geometrie),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
