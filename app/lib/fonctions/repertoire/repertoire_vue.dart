import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' show EtatSon, Rangement;

import '../ecran_simple.dart';
import '../import/import_view_model.dart';
import '../morceau/livre_vue.dart';
import '../navigation/navigation_view_model.dart';
import '../reglages/mise_a_jour_view_model.dart';
import '../services.dart';
import '../textes.dart';
import 'pochettes.dart';
import 'repertoire_etat.dart';
import 'repertoire_view_model.dart';

const _entete = EnteteTok(onglet: Onglet.repertoire);

class RepertoireVue extends ConsumerWidget {
  const RepertoireVue({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navigation = ref.read(navigationProvider.notifier);
    final etat = ref.watch(repertoireProvider);
    final vm = ref.read(repertoireProvider.notifier);
    void ajouter() => navigation.aller(const LieuImport());
    // Ce que l'utilisateur doit savoir, et où aller pour en savoir plus.
    final nouvelle = ref.watch(importProvider.select((i) => i.nouvelle));
    final sansSon = (ref.watch(preparationDuSonProvider).value ?? EtatSon.pret) != EtatSon.pret;
    final avis = {
      ?nouvelle: ajouter,
      if (ref.watch(miseAJourVmProvider.select((m) => m.nouvelle != null)))
        'Une nouvelle version est là': () =>
            navigation.aller(const LieuReglages(PageDeReglages.aPropos)),
      if (etat.abime) 'Un fichier était illisible': () => navigation.aller(const LieuProgres()),
      if (sansSon)
        'Pas de son. Pourquoi ?': () => navigation.aller(const LieuReglages(PageDeReglages.son)),
    };
    final morceaux = etat.morceaux;
    if (morceaux == null) return const EcranTok(titre: 'Répertoire', entete: _entete);
    final actuel = etat.actuel;
    if (actuel == null) return _silence(vm, ajouter);
    return switch (etat.geste) {
      Geste.feuilleter => _bac(etat, morceaux, actuel, vm, ajouter, avis),
      Geste.renommer => _renommer(etat, vm),
      Geste.supprimer => _supprimer(actuel, vm),
    };
  }
}

EcranTok _bac(
  EtatRepertoire etat,
  List<Rangement> morceaux,
  Rangement actuel,
  RepertoireViewModel vm,
  VoidCallback ajouter,
  Map<String, VoidCallback> avis,
) => EcranTok(
  titre: 'Répertoire',
  entete: _entete,
  haut: 104,
  coin: [
    BoutonTok('Ajouter un morceau', style: StyleBouton.plein, action: ajouter),
    for (final MapEntry(key: texte, value: action) in avis.entries)
      BoutonTok(texte, style: StyleBouton.clair, action: action),
  ],
  contenu: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const TitreEcran('Répertoire'),
      const SizedBox(height: 4),
      BacDeDisques(
        nombre: morceaux.length,
        choisi: etat.choisi,
        onChoix: vm.toucher,
        pochette: (rang) {
          final m = morceaux[rang];
          return (
            titre: m.fiche.titre,
            forme: pochetteDe(m.fiche.id),
            sillons: sillonsDe(m.disque),
          );
        },
      ),
      const SizedBox(height: 14),
      TexteTok(actuel.fiche.titre, ecriture: Ecriture.titre, taille: 40, lignes: 1),
      const SizedBox(height: 4),
      TexteTok(_resume(actuel), ecriture: Ecriture.note),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          BoutonTok('Renommer', action: vm.renommer),
          BoutonTok('Supprimer', action: vm.demanderASupprimer),
        ],
      ),
    ],
  ),
  piano: const PianoQuiMarche(),
  etiquettes: [
    Etiquette(touche: 47, texte: 'Suivant', action: vm.suivant),
    Etiquette(touche: 60, texte: 'Ouvrir', principale: true, action: vm.ouvrir),
  ],
  raccourcis: {
    const SingleActivator(LogicalKeyboardKey.arrowRight): vm.suivant,
    const SingleActivator(LogicalKeyboardKey.arrowLeft): vm.precedent,
  },
);

String _resume(Rangement m) {
  final compositeur = m.fiche.compositeur.isEmpty ? '' : '${m.fiche.compositeur}. ';
  final passages = '${pluriel(m.disque.graves, 'passage')} sur ${m.fiche.passages}';
  return '$compositeur${m.disque.graves == 0 ? 'Pas commencé' : passages}';
}

EcranTok _silence(RepertoireViewModel vm, VoidCallback ajouter) => ecranSimple(
  nom: 'Répertoire vide',
  titre: const TitreEcran(
    'Silence radio.',
    phrase: 'Aucun morceau pour l’instant. Ajoute le tien, ou commence avec un classique.',
  ),
  details: [
    Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 24,
      children: [
        const CadreEnPointilles.vide(),
        const CadreEnPointilles.vide(),
        PochetteAAjouter(action: ajouter),
        const CadreEnPointilles.vide(),
        const CadreEnPointilles.vide(),
      ],
    ),
  ],
  piano: const PianoQuiMarche(pose: Pose.dodo),
  etiquettes: [
    Etiquette(touche: 50, texte: 'Essayer l’Ode à la joie', action: vm.essayerLOde),
    Etiquette(touche: 67, texte: 'Ajouter un morceau', principale: true, action: ajouter),
  ],
);

EcranTok _renommer(EtatRepertoire etat, RepertoireViewModel vm) => ecranSimple(
  nom: 'Renommer un morceau',
  haut: 104,
  titre: const TitreEcran('Un autre nom ?'),
  details: [
    ChampsDuMorceau(
      titre: etat.titre,
      compositeur: etat.compositeur,
      onTitre: vm.ecrireTitre,
      onCompositeur: vm.ecrireCompositeur,
    ),
  ],
  etiquettes: [
    Etiquette(touche: 50, texte: 'Annuler', action: vm.annuler),
    Etiquette(touche: 67, texte: 'Garder ce nom', principale: true, action: vm.garderLeNom),
  ],
  retour: vm.annuler,
);

EcranTok _supprimer(Rangement m, RepertoireViewModel vm) => ecranSimple(
  nom: 'Supprimer un morceau',
  titre: TitreEcran(
    'On l’enlève ?',
    phrase:
        '« ${m.fiche.titre} » et ce que tu as gravé dessus disparaîtront de Tok.\n'
        'Le fichier que tu avais ajouté ne bouge pas.',
  ),
  etiquettes: [
    Etiquette(touche: 50, texte: 'Le garder', principale: true, action: vm.annuler),
    Etiquette(touche: 67, texte: 'Le supprimer', action: vm.supprimer),
  ],
  retour: vm.annuler,
);

/// Le titre et le compositeur, à modifier.
class ChampsDuMorceau extends StatelessWidget {
  const ChampsDuMorceau({
    super.key,
    required this.titre,
    required this.compositeur,
    required this.onTitre,
    required this.onCompositeur,
  });

  final String titre;
  final String compositeur;
  final ValueChanged<String> onTitre;
  final ValueChanged<String> onCompositeur;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 14,
    children: [
      ChampTexte(libelle: 'Titre', valeur: titre, taille: 38, onChange: onTitre),
      ChampTexte(libelle: 'Compositeur', valeur: compositeur, onChange: onCompositeur),
    ],
  );
}
