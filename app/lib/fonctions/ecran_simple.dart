import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';

/// Un écran avec un grand titre, ce qui le suit et des étiquettes : la forme la plus courante.
/// Échap fait [retour], quand il y en a un.
EcranTok ecranSimple({
  required String nom,
  required TitreEcran titre,
  required List<Etiquette> etiquettes,
  EnteteTok entete = const EnteteTok(onglet: Onglet.repertoire),
  double haut = 116,
  double espace = 28,
  List<Widget> details = const [],
  PianoQuiMarche? piano = const PianoQuiMarche(taille: 250),
  bool pianoCentre = false,
  Widget? clavier,
  VoidCallback? retour,
  bool clavierLibre = false,
}) => EcranTok(
  titre: nom,
  entete: entete,
  haut: haut,
  contenu: Column(mainAxisSize: MainAxisSize.min, spacing: espace, children: [titre, ...details]),
  piano: piano,
  pianoCentre: pianoCentre,
  clavier: clavier,
  etiquettes: etiquettes,
  clavierLibre: clavierLibre,
  raccourcis: {const SingleActivator(LogicalKeyboardKey.escape): ?retour},
);
