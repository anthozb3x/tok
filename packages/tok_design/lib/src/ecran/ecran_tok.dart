import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../base/mesures.dart';
import '../base/tons.dart';
import '../base/typo.dart';
import '../clavier/clavier_dessine.dart';
import '../clavier/etiquette.dart';
import '../clavier/geometrie_clavier.dart';
import '../clavier/note_qui_descend.dart';
import '../clavier/touche_dessinee.dart';
import '../dessins/fond_de_sillons.dart';
import '../dessins/piano_qui_marche.dart';
import 'ambiance.dart';
import 'entete_tok.dart';

/// Le cadre de tous les écrans : entête, contenu, piano, étiquettes et clavier.
///
/// Les écrans sont dessinés pour 1440 x 900. Dans une fenêtre plus petite, le contenu et le
/// piano rétrécissent ensemble pour ne jamais se toucher.
class EcranTok extends StatefulWidget {
  const EcranTok({
    super.key,
    required this.titre,
    this.entete = const EnteteTok(),
    this.contenu,
    this.haut = 92,
    this.coin = const [],
    this.couloir,
    this.piano,
    this.pianoCentre = false,
    this.etiquettes = const [],
    this.clavier,
    this.inverse = false,
    this.raccourcis = const {},
    this.clavierLibre = false,
  });

  /// Le nom de l'écran, pour les lecteurs d'écran.
  final String titre;
  final EnteteTok entete;
  final Widget? contenu;

  /// Où commence le contenu, sur un écran de 900 px de haut.
  final double haut;

  /// Des boutons en haut à gauche.
  final List<Widget> coin;
  final CouloirDeNotes? couloir;
  final PianoQuiMarche? piano;
  final bool pianoCentre;
  final List<Etiquette> etiquettes;

  /// Par défaut, le clavier du joueur au repos.
  final Widget? clavier;
  final bool inverse;

  /// Des touches du PC, en plus de la tabulation : Échap, les flèches.
  final Map<ShortcutActivator, VoidCallback> raccourcis;

  /// Le clavier répond à l'écran, pas aux étiquettes : on peut y jouer n'importe quelle note.
  final bool clavierLibre;

  static const modele = Size(1440, 900);

  @override
  State<EcranTok> createState() => _EcranTokState();
}

class _EcranTokState extends State<EcranTok> {
  StreamSubscription<int>? _appuis;
  Ambiance? _ambiance;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ambiance = Ambiance.de(context);
    if (ambiance.appuis != _ambiance?.appuis) {
      _appuis?.cancel();
      _appuis = ambiance.appuis.listen(_jouer);
    }
    _ambiance = ambiance;
  }

  @override
  void dispose() {
    _appuis?.cancel();
    super.dispose();
  }

  /// Jouer la touche d'une étiquette la déclenche.
  void _jouer(int midi) {
    if (widget.clavierLibre) return;
    final touches = _ambiance!.plage.placer([for (final e in widget.etiquettes) e.touche]);
    final rang = touches.indexOf(midi);
    if (rang >= 0) widget.etiquettes[rang].action?.call();
  }

  @override
  Widget build(BuildContext context) => Encrage(
    inverse: widget.inverse,
    child: Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: widget.titre,
      child: DefaultTextStyle(
        style: Typo.corps(widget.inverse ? Tons.papier : Tons.encre),
        child: CallbackShortcuts(
          bindings: widget.raccourcis,
          child: FocusScope(
            autofocus: true,
            child: LayoutBuilder(builder: (context, c) => _composer(context, c.biggest)),
          ),
        ),
      ),
    ),
  );

  Widget _composer(BuildContext context, Size fenetre) {
    final echelle = min(
      1.0,
      min(fenetre.width / EcranTok.modele.width, fenetre.height / EcranTok.modele.height),
    );
    final haut = max(Mesures.entete, widget.haut * echelle);
    final piano = widget.piano;
    final hauteurPiano = (piano?.taille ?? 0) * 0.76 * echelle;
    final reserve = max(
      widget.etiquettes.isEmpty ? 0.0 : Mesures.etiquettes + Mesures.air,
      widget.pianoCentre ? hauteurPiano : 0.0,
    );
    // Les boutons du coin tiennent à gauche de la partition.
    final coin =
        (fenetre.width - Mesures.partition * min(1, fenetre.width / EcranTok.modele.width)) / 2 -
        Mesures.marge -
        Mesures.air;
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Tons.papier),
        AnimatedOpacity(
          opacity: widget.inverse ? 1 : 0,
          duration: dureeSelon(context, Mouvements.encre),
          curve: Curves.ease,
          child: const FondDeSillons(),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: haut,
          bottom: Mesures.clavier + reserve,
          child: widget.couloir == null
              ? FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.topCenter, child: _contenu())
              : Column(
                  children: [
                    FittedBox(fit: BoxFit.scaleDown, child: _contenu()),
                    const SizedBox(height: 4),
                    Expanded(child: widget.couloir!),
                    const SizedBox(height: Mesures.etiquettes),
                  ],
                ),
        ),
        Positioned(top: 0, left: 0, right: 0, child: widget.entete),
        Positioned(
          top: 92,
          left: Mesures.marge,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              for (final bouton in widget.coin)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: coin),
                  child: FittedBox(fit: BoxFit.scaleDown, child: bouton),
                ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: Mesures.clavier,
          height: Mesures.etiquettes,
          child: RangeeEtiquettes(etiquettes: widget.etiquettes, plage: Ambiance.de(context).plage),
        ),
        Positioned(left: 0, right: 0, bottom: 0, child: widget.clavier ?? const ClavierDuJoueur()),
        if (piano != null)
          Positioned(
            right: widget.pianoCentre ? 0 : -14 * echelle,
            left: widget.pianoCentre ? 0 : null,
            bottom: Mesures.clavier + 1,
            child: IgnorePointer(
              child: Center(
                heightFactor: 1,
                child: SizedBox(
                  height: hauteurPiano,
                  child: FittedBox(alignment: Alignment.bottomCenter, child: piano),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _contenu() => ConstrainedBox(
    constraints: BoxConstraints(minWidth: EcranTok.modele.width),
    child: Center(widthFactor: 1, heightFactor: 1, child: widget.contenu),
  );
}

/// Le clavier du joueur : ses touches enfoncées, et la souris pour en jouer.
class ClavierDuJoueur extends StatelessWidget {
  const ClavierDuJoueur({
    super.key,
    this.zoom,
    this.etats = const {},
    this.noms = const {},
    this.enfoncees = const {},
    this.eteint = false,
    this.vague = false,
  });

  /// Une partie du clavier. Par défaut, on le voit en entier.
  final PlageDeTouches? zoom;
  final Map<int, EtatTouche> etats;
  final Map<int, String> noms;

  /// Des touches que Tok joue lui-même.
  final Set<int> enfoncees;
  final bool eteint;
  final bool vague;

  @override
  Widget build(BuildContext context) {
    final ambiance = Ambiance.de(context);
    return ValueListenableBuilder(
      valueListenable: ambiance.enfoncees,
      builder: (_, joueur, _) => ClavierDessine(
        plage: zoom ?? ambiance.plage,
        etats: etats,
        noms: noms,
        enfoncees: {...enfoncees, ...joueur},
        eteint: eteint,
        vague: vague,
        onAppui: ambiance.onAppui,
        onRelache: ambiance.onRelache,
      ),
    );
  }
}
