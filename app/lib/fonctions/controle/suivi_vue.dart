import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';

import '../ecran_simple.dart';
import 'controle_view_model.dart';

/// Tok joue ce qu'il a lu, et montre la page : on entend tout de suite ce qui cloche.
EcranTok suivi(SuiviDeLaPhoto s, ControleViewModel vm) => ecranSimple(
  nom: 'Écouter en suivant la photo',
  haut: 92,
  espace: 16,
  titre: TitreEcran(
    'Suis ta feuille.',
    taille: 72,
    note: 'Page ${s.page + 1}, mesure ${s.mesure} sur ${s.ouvert.morceau.mesures.length}',
  ),
  details: [
    CarteTok(
      largeur: 900,
      marges: const EdgeInsets.all(16),
      contenu: SizedBox(
        height: 360,
        child: ImageDeFichier(
          s.ouvert.photoDe(s.mesure) ?? '',
          description: 'La page ${s.page + 1} que tu as prise en photo',
        ),
      ),
    ),
  ],
  piano: const PianoQuiMarche(pose: Pose.marche, taille: 206),
  clavier: ClavierDuJoueur(etats: {for (final h in s.tok) h.midi: EtatTouche.aJouer}),
  etiquettes: [
    Etiquette(touche: 47, texte: 'Arrêter', action: vm.arreter),
    Etiquette(touche: 65, texte: 'Cette note est fausse', principale: true, action: vm.signaler),
  ],
  retour: vm.arreter,
);
