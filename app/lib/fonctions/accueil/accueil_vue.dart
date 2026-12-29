import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Sillon;

import '../clavier/clavier_view_model.dart';
import '../ecran_simple.dart';
import 'accueil_view_model.dart';

/// Le premier lancement : écrans 01 à 03.
class AccueilVue extends ConsumerWidget {
  const AccueilVue({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(accueilProvider);
    final vm = ref.read(accueilProvider.notifier);
    final actif = ref.watch(claviersProvider).actif;
    final entete = EnteteTok(
      navigation: false,
      etatClavier: actif == null ? EtatClavier.aucun : EtatClavier.trouve,
    );
    return switch (etat.etape) {
      Etape.bienvenue => _bienvenue(entete, vm),
      Etape.brancher => _brancher(entete, vm, actif),
      Etape.grave || Etape.aigue => _regler(entete, vm, etat, Ambiance.de(context).plage),
    };
  }
}

EcranTok _bienvenue(EnteteTok entete, AccueilViewModel vm) => ecranSimple(
  nom: 'Bienvenue',
  entete: entete,
  haut: 132,
  titre: const TitreEcran(
    'Apprends un vrai morceau.',
    taille: 112,
    phrase: 'Passage par passage, sur ton clavier. Moi, je marche au tempo.',
  ),
  piano: const PianoQuiMarche(pose: Pose.marche, taille: 500),
  pianoCentre: true,
  etiquettes: [
    Etiquette(touche: 48, texte: 'Aller au répertoire', action: vm.terminer),
    Etiquette(touche: 83, texte: 'Commencer', principale: true, action: vm.commencer),
  ],
);

EcranTok _brancher(EnteteTok entete, AccueilViewModel vm, ClavierMidi? actif) => ecranSimple(
  nom: 'Brancher le clavier',
  entete: entete,
  espace: 4,
  titre: TitreEcran(
    actif == null ? 'Branche ton piano.' : 'Je l’ai trouvé.',
    phrase: actif == null ? 'En USB, je le trouve tout seul.' : '${actif.nom} est prêt.',
  ),
  details: [PriseDessinee(sens: Axis.vertical, debranchee: actif == null)],
  piano: PianoQuiMarche(pose: actif == null ? Pose.dodo : Pose.attend),
  clavier: ClavierDuJoueur(eteint: actif == null),
  etiquettes: [
    Etiquette(touche: 50, texte: 'Jouer sans clavier', action: vm.terminer),
    Etiquette(
      touche: 83,
      texte: 'C’est branché',
      principale: true,
      // Sans clavier, il n'y a rien à régler : l'étiquette attend.
      action: actif == null ? null : vm.regler,
    ),
  ],
);

EcranTok _regler(EnteteTok entete, AccueilViewModel vm, EtatAccueil etat, PlageDeTouches plage) {
  final grave = etat.grave;
  return ecranSimple(
    nom: 'Régler le clavier',
    entete: entete,
    titre: grave == null
        ? const TitreEcran(
            'Joue la plus grave.',
            phrase:
                'La première touche, tout à gauche. Ensuite, ce sera la plus aiguë.\n'
                'Comme ça, je sais combien de touches tu as.',
          )
        : TitreEcran(
            'Et la plus aiguë ?',
            phrase: etat.tropCourt
                ? 'Celle-là est trop près de l’autre. Joue la dernière touche, tout à droite.'
                : 'La plus grave, c’est un ${grave.nom()}. '
                      'Maintenant, joue la dernière touche à droite.\n'
                      'Comme ça, je sais combien de touches tu as.',
          ),
    piano: const PianoQuiMarche(),
    pianoCentre: true,
    clavierLibre: true,
    clavier: ClavierDuJoueur(
      etats: grave == null
          ? {plage.premiere: EtatTouche.aJouer}
          : {grave.midi: EtatTouche.aJouer, plage.derniere: EtatTouche.fausse},
    ),
    etiquettes: [Etiquette(touche: 83, texte: 'Passer le réglage', action: vm.terminer)],
  );
}
