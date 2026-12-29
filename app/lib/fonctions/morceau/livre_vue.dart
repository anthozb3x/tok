import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Sillon;

import '../textes.dart';
import 'morceau_etat.dart';
import 'morceau_view_model.dart';
import 'partition_du_passage.dart';

/// Le livre : un passage par double page.
/// [horsClavier] notes demandent une touche que le clavier du joueur n'a pas.
EcranTok livre(
  MorceauPose pose,
  MorceauViewModel vm, {
  required VoidCallback verifier,
  int horsClavier = 0,
}) => EcranTok(
  titre: '${pose.morceau.titre}, passage ${pose.numero}',
  entete: enteteDuMorceau(pose, vm),
  contenu: _Contenu(
    pose: pose,
    message: pose.doute != null
        ? 'Une mesure est à vérifier avant de graver ce passage.'
        : horsClavier == 0
        ? null
        : 'Ton clavier est trop court pour ce passage : il manque la touche '
              'de ${pluriel(horsClavier, 'note')}.',
  ),
  coin: [
    if (pose.doute case final doute?)
      BoutonTok('Vérifier la mesure ${doute.mesure}', style: StyleBouton.clair, action: verifier),
  ],
  piano: const PianoQuiMarche(),
  etiquettes: [
    Etiquette(touche: 40, texte: 'Page d’avant', action: vm.pagePrecedente),
    Etiquette(touche: 47, texte: 'Page d’après', action: vm.pageSuivante),
    Etiquette(touche: 53, texte: 'Écouter', action: vm.ecouter),
    Etiquette(touche: 60, texte: 'Apprendre', principale: true, action: vm.apprendre),
    Etiquette(touche: 67, texte: 'Prise', principale: true, action: vm.prise),
    Etiquette(touche: 74, texte: pose.mains.texte, action: vm.changerDeMains),
  ],
  raccourcis: {
    const SingleActivator(LogicalKeyboardKey.arrowLeft): vm.pagePrecedente,
    const SingleActivator(LogicalKeyboardKey.arrowRight): vm.pageSuivante,
  },
);

/// Une prise vient d'être gravée : le même livre, sur fond d'encre.
EcranTok gravee(MorceauPose pose, PriseGravee phase, MorceauViewModel vm) {
  final meilleure = phase.meilleure;
  return EcranTok(
    titre: 'Passage ${pose.numero} gravé',
    entete: enteteDuMorceau(pose, vm),
    inverse: true,
    contenu: _Contenu(
      pose: pose,
      trace: true,
      message: meilleure == null
          ? null
          : '${pourcent(phase.prise.score.valeur)} cette fois. Ta meilleure prise reste : '
                '${pourcent(meilleure.score.valeur)}.',
    ),
    piano: const PianoQuiMarche(pose: Pose.saut),
    clavier: const ClavierDuJoueur(vague: true),
    etiquettes: [
      Etiquette(touche: 60, texte: 'Passage suivant', principale: true, action: vm.passageSuivant),
    ],
  );
}

EnteteTok enteteDuMorceau(MorceauPose pose, MorceauViewModel vm) =>
    EnteteTok(onglet: Onglet.morceau, tempo: pose.vitesse.pourcent, onTempo: vm.changerDeVitesse);

/// Les sillons du disque, un par passage.
List<Sillon?> sillonsDe(Disque disque) => [
  for (var p = 1; p <= disque.passages; p++)
    if (disque.prise(p) case final prise?) [for (final i in prise.intensites) i.valeur] else null,
];

class _Contenu extends StatelessWidget {
  const _Contenu({required this.pose, this.trace = false, this.message});

  final MorceauPose pose;
  final bool trace;
  final String? message;

  @override
  Widget build(BuildContext context) {
    final disque = pose.pupitre.disque;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 28,
      children: [
        TitreEcran(
          '${disque.graves} sur ${disque.passages}',
          taille: 92,
          note: pose.message ?? message ?? 'passages gravés',
        ),
        LivreOuvert(
          numero: pose.numero,
          gauche: _PageDuPassage(pose: pose, trace: trace),
          droite: PartitionDuPassage(pose: pose),
        ),
      ],
    );
  }
}

class _PageDuPassage extends StatelessWidget {
  const _PageDuPassage({required this.pose, required this.trace});

  final MorceauPose pose;
  final bool trace;

  @override
  Widget build(BuildContext context) {
    final passage = pose.passage;
    final prise = pose.pupitre.disque.prise(pose.numero);
    final mesures = passage.premiere == passage.derniere
        ? 'Mesure ${passage.premiere}'
        : 'Mesures ${passage.premiere} à ${passage.derniere}';
    return Stack(
      fit: StackFit.expand,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TexteTok('Passage ${pose.numero}', ecriture: Ecriture.titre, taille: 50),
            TexteTok('$mesures\n${(prise?.mains ?? pose.mains).texte}', ecriture: Ecriture.note),
            const Spacer(),
            // Le disque prend l'autre moitié de la page.
            SizedBox(
              width: 172,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.bottomLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TexteTok(
                      prise == null ? 'À graver' : pourcent(prise.score.valeur),
                      ecriture: Ecriture.chiffre,
                    ),
                    TexteTok(
                      prise == null ? 'aucune prise' : 'de notes justes',
                      ecriture: Ecriture.note,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: DisqueDessine(
            sillons: sillonsDe(pose.pupitre.disque),
            dernier: prise == null ? null : pose.numero - 1,
            trace: trace,
          ),
        ),
      ],
    );
  }
}
