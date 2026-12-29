import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../textes.dart';
import 'livre_vue.dart';
import 'morceau_etat.dart';
import 'morceau_view_model.dart';
import 'partition_du_passage.dart';

const _entete = EnteteTok(onglet: Onglet.morceau);

/// Les tempos proposés en pause.
const _tempos = [50, 60, 70, 80, 100];

typedef _Suite = (String texte, VoidCallback action);

/// La forme commune des arrêts : un grand mot, une phrase, de quoi voir ou régler, trois suites.
EcranTok _arret({
  required String titre,
  required String mot,
  required String phrase,
  required List<Widget> details,
  required PianoQuiMarche piano,
  required MorceauViewModel vm,
  required _Suite autre,
  required _Suite principale,
  EnteteTok entete = _entete,
  Map<ShortcutActivator, VoidCallback> raccourcis = const {},
}) => EcranTok(
  titre: titre,
  entete: entete,
  haut: 104,
  contenu: Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 28,
    children: [
      TitreEcran(mot, taille: 120, phrase: phrase),
      ...details,
    ],
  ),
  piano: piano,
  etiquettes: [
    Etiquette(touche: 47, texte: 'Au livre', action: vm.auLivre),
    Etiquette(touche: 57, texte: autre.$1, action: autre.$2),
    Etiquette(touche: 69, texte: principale.$1, principale: true, action: principale.$2),
  ],
  raccourcis: raccourcis,
);

EcranTok pause(MorceauPose pose, EnPause phase, MorceauViewModel vm) =>
    phase.debranche ? _debranche(phase, vm) : _pause(pose, phase, vm);

EcranTok _pause(MorceauPose pose, EnPause phase, MorceauViewModel vm) => _arret(
  titre: 'Pause',
  mot: 'Pause.',
  phrase: 'Passage ${pose.numero}, mesure ${phase.mesure}. Tu reprends où tu veux.',
  details: [
    CarteTok(
      largeur: 860,
      marges: CarteTok.etroites,
      contenu: PileDeReglages(
        lignes: [
          LigneDeReglage(
            titre: 'Tempo',
            aide: 'Va lentement, c’est comme ça que ça rentre.',
            controle: ChoixSegmente(
              nom: 'Tempo',
              choix: [for (final t in _tempos) pourcent(t)],
              actif: _tempos.indexOf(pose.vitesse.pourcent),
              onChoix: (i) => vm.changerDeVitesse(Vitesse(_tempos[i])),
            ),
          ),
          LigneDeReglage(
            titre: 'Mains',
            controle: ChoixSegmente(
              nom: 'Mains',
              choix: const ['Droite', 'Gauche', 'Les deux'],
              actif: pose.mains.index,
              onChoix: (i) => vm.changerDeMains(MainsJouees.values[i]),
            ),
          ),
        ],
      ),
    ),
  ],
  piano: const PianoQuiMarche(taille: 240),
  vm: vm,
  autre: ('Recommencer', vm.recommencer),
  principale: ('Reprendre', vm.reprendre),
  raccourcis: {const SingleActivator(LogicalKeyboardKey.escape): vm.reprendre},
);

EcranTok _debranche(EnPause phase, MorceauViewModel vm) => EcranTok(
  titre: 'Clavier débranché',
  entete: const EnteteTok(onglet: Onglet.morceau, etatClavier: EtatClavier.aucun),
  haut: 116,
  contenu: Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 28,
    children: [
      TitreEcran(
        'Ton clavier est parti.',
        phrase:
            'J’ai mis en pause, rien n’est perdu. '
            'Rebranche-le et on reprend mesure ${phase.mesure}.',
      ),
      const PriseDessinee(debranchee: true),
    ],
  ),
  piano: const PianoQuiMarche(pose: Pose.dodo, taille: 270),
  clavier: const ClavierDuJoueur(eteint: true),
  etiquettes: [
    Etiquette(touche: 47, texte: 'Au livre', action: vm.auLivre),
    Etiquette(
      touche: 67,
      texte: 'Jouer avec le clavier du PC',
      principale: true,
      action: vm.reprendre,
    ),
  ],
);

EcranTok bilan(
  MorceauPose pose,
  AuBilan phase,
  MorceauViewModel vm, {
  required VoidCallback verifier,
}) => switch (phase) {
  AuBilan(mode: Mode.prise, :final resultat) =>
    resultat.score.grave && pose.doute != null
        ? _retenue(pose, phase, vm, pose.doute!, verifier)
        : _presque(pose, phase, vm),
  _ => _appris(pose, phase, vm),
};

/// La prise est bonne, mais la partition est peut-être fausse.
EcranTok _retenue(
  MorceauPose pose,
  AuBilan phase,
  MorceauViewModel vm,
  Doute doute,
  VoidCallback verifier,
) => _arret(
  titre: 'Prise réussie, à vérifier',
  mot: 'Bien joué.',
  phrase:
      '${pourcent(phase.resultat.score.valeur)}, mais je ne la grave pas : '
      'je ne suis pas sûr d’avoir bien lu la mesure ${doute.mesure}.',
  details: [CarteDuRuban(pose: pose, mesureSurlignee: doute.mesure)],
  piano: const PianoQuiMarche(taille: 270),
  vm: vm,
  autre: ('Recommencer', vm.recommencer),
  principale: ('Vérifier la mesure ${doute.mesure}', verifier),
);

EcranTok _presque(MorceauPose pose, AuBilan phase, MorceauViewModel vm) {
  final r = phase.resultat;
  final mesure = r.mesureQuiCoince;
  final erreurs = r.erreurs == 0 ? '' : ' et ${pluriel(r.erreurs, 'fausse note')}';
  final coince = mesure == null ? '' : ' Ça coince mesure $mesure.';
  // Avec trop de fausses notes, même tout jouer ne suffit pas.
  final besoin = r.justesPourGraver > r.justes ? 'il en faut ${r.justesPourGraver}' : 'c’est trop';
  return _arret(
    titre: 'Prise ratée',
    mot: 'Presque.',
    phrase:
        '${pluriel(r.justes, 'note')} ${r.justes > 1 ? 'justes' : 'juste'} '
        'sur ${r.notes.length}$erreurs, $besoin.$coince',
    details: [
      CarteDuRuban(pose: pose, ratees: {for (final n in r.ratees) n.id}, mesureSurlignee: mesure),
      if (r.ratees.isNotEmpty)
        const TexteTok('Les notes rayées sont à revoir.', ecriture: Ecriture.note),
    ],
    piano: const PianoQuiMarche(pose: Pose.rate, taille: 270),
    vm: vm,
    autre: ('Tout reprendre', vm.recommencer),
    principale: (
      mesure == null ? 'Travailler le passage' : 'Travailler la mesure $mesure',
      () => vm.apprendre(mesure: mesure),
    ),
  );
}

EcranTok _appris(MorceauPose pose, AuBilan phase, MorceauViewModel vm) {
  final r = phase.resultat;
  final fautes = r.erreurs == 0 ? 'Aucune fausse note.' : '${pluriel(r.erreurs, 'fausse note')}.';
  return _arret(
    titre: 'Passage appris',
    entete: enteteDuMorceau(pose, vm),
    mot: 'Ça rentre.',
    phrase: '${pourcent(r.score.valeur)}. $fautes Maintenant, essaie au tempo.',
    details: [CarteDuRuban(pose: pose)],
    piano: const PianoQuiMarche(taille: 270),
    vm: vm,
    autre: ('Recommencer', vm.recommencer),
    principale: ('Faire une prise', vm.prise),
  );
}

EcranTok toutEstGrave(MorceauPose pose, MorceauViewModel vm, {required VoidCallback autreMorceau}) {
  final disque = pose.pupitre.disque;
  return EcranTok(
    titre: 'Tout est gravé',
    entete: _entete,
    haut: 108,
    inverse: true,
    contenu: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 64,
      children: [
        DisqueDessine(
          sillons: sillonsDe(disque),
          taille: 400,
          contour: true,
          trace: true,
          dernier: pose.numero - 1,
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 24,
          children: [
            TitreEcran(
              'Tout est\ngravé.',
              taille: 124,
              alignement: TextAlign.start,
              phrase: '${pose.morceau.titre}, en entier. Joue ce morceau à quelqu’un.',
            ),
            SizedBox(
              width: 620,
              child: Wrap(
                spacing: 32,
                runSpacing: 12,
                children: [
                  for (final MapEntry(key: p, value: sillon) in disque.sillons.entries)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TexteTok('Passage $p', ecriture: Ecriture.note),
                        TexteTok(pourcent(sillon.prise.score.valeur), ecriture: Ecriture.chiffre),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
    piano: const PianoQuiMarche(pose: Pose.saut, taille: 230),
    clavier: const ClavierDuJoueur(vague: true),
    etiquettes: [
      Etiquette(touche: 52, texte: 'Réécouter mes prises', action: vm.reecouterLesPrises),
      Etiquette(
        touche: 67,
        texte: 'Choisir un autre morceau',
        principale: true,
        action: autreMorceau,
      ),
    ],
  );
}
