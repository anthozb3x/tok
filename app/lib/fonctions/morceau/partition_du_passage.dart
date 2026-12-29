import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart';

import 'morceau_etat.dart';

/// La partition d'un passage, en page pour le livre ou en ruban pour le jeu.
/// Le dessin n'est relu que s'il change.
class PartitionDuPassage extends StatefulWidget {
  const PartitionDuPassage({
    super.key,
    required this.pose,
    this.ruban = false,
    this.jeu,
    this.ratees = const {},
    this.mesureSurlignee,
  });

  final MorceauPose pose;
  final bool ruban;
  final EnJeu? jeu;
  final Set<IdNote> ratees;

  /// Le numéro d'une mesure à surligner.
  final int? mesureSurlignee;

  @override
  State<PartitionDuPassage> createState() => _PartitionDuPassageState();
}

class _PartitionDuPassageState extends State<PartitionDuPassage> {
  String? _source;
  Dessin? _dessin;

  String? get _svg {
    final dessins = widget.pose.pupitre.ouvert.dessins;
    return (widget.ruban ? dessins.rubans : dessins.pages).elementAtOrNull(widget.pose.numero - 1);
  }

  void _relire() {
    final svg = _svg;
    if (identical(svg, _source)) return;
    _source = svg;
    _dessin = svg == null ? null : lireDessinVerovio(svg);
  }

  @override
  Widget build(BuildContext context) {
    _relire();
    final dessin = _dessin;
    if (dessin == null) return const _SansDessin();
    final passage = widget.pose.passage;
    final jeu = widget.jeu;
    final surlignee = widget.mesureSurlignee;
    return PartitionDessinee(
      dessin: dessin,
      description:
          'Partition du passage ${passage.numero}, mesures ${passage.premiere} à ${passage.derniere}',
      ruban: widget.ruban,
      liaisons: {
        for (final n in widget.pose.morceau.notesDe(passage))
          for (final l in n.liees) l.valeur: n.id.valeur,
      },
      etats: {
        for (final id in jeu?.jouees ?? const <IdNote>{}) id.valeur: EtatNote.jouee,
        for (final id in {...?jeu?.ratees, ...widget.ratees}) id.valeur: EtatNote.ratee,
      },
      pas: [for (final n in jeu?.courantes ?? const <Note>[]) n.id.valeur],
      mesureSurlignee: surlignee == null ? null : surlignee - passage.premiere,
    );
  }
}

/// Un fichier MIDI n'a que des notes.
class _SansDessin extends StatelessWidget {
  const _SansDessin();

  @override
  Widget build(BuildContext context) => const Center(
    child: TexteTok(
      'Ce morceau vient d’un fichier MIDI.\nIl n’a pas de partition, mais tu peux le jouer.',
      ecriture: Ecriture.note,
      alignement: TextAlign.center,
    ),
  );
}

/// Le ruban dans sa carte, en haut des écrans de jeu.
class CarteDuRuban extends StatelessWidget {
  const CarteDuRuban({
    super.key,
    required this.pose,
    this.jeu,
    this.ratees = const {},
    this.mesureSurlignee,
  });

  static const hauteur = 156.0;

  final MorceauPose pose;
  final EnJeu? jeu;
  final Set<IdNote> ratees;
  final int? mesureSurlignee;

  @override
  Widget build(BuildContext context) => CarteTok(
    largeur: Mesures.partition,
    marges: CarteTok.partition,
    contenu: SizedBox(
      height: hauteur,
      child: PartitionDuPassage(
        pose: pose,
        ruban: true,
        jeu: jeu,
        ratees: ratees,
        mesureSurlignee: mesureSurlignee,
      ),
    ),
  );
}
