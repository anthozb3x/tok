import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' show RaisonEchec;

import '../ecran_simple.dart';
import '../repertoire/pochettes.dart';
import '../repertoire/repertoire_vue.dart';
import 'import_view_model.dart';

/// Ajouter un morceau : du choix du fichier à « C'est prêt. »
class ImportVue extends ConsumerWidget {
  const ImportVue({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.read(importProvider.notifier);
    return switch (ref.watch(importProvider)) {
      ChoixDuFichier() => _depose(vm),
      final DejaLa e => _dejaLa(e, vm),
      final LectureEnCours e => _jeLis(e, vm),
      final MorceauPret e => _pret(e, vm),
      final ImportRate e => _rate(e, vm),
    };
  }
}

EcranTok _depose(ImportViewModel vm) => ecranSimple(
  nom: 'Ajouter un morceau',
  haut: 108,
  titre: const TitreEcran('Dépose ton morceau.'),
  details: [
    CadreEnPointilles(
      rayon: 30,
      marge: 18,
      enfant: IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            CarteDeFormat(
              format: FormatDeFichier.partition,
              titre: 'Partition',
              aide: 'Le plus sûr. Tout est déjà écrit.\n.musicxml, .mxl',
              action: () => vm.choisir(ImportViewModel.partitions),
            ),
            CarteDeFormat(
              format: FormatDeFichier.midi,
              titre: 'Fichier MIDI',
              aide: 'Les notes sont bonnes, mais il n’y a pas de partition à afficher.\n.mid',
              action: () => vm.choisir(ImportViewModel.midi),
            ),
            CarteDeFormat(
              format: FormatDeFichier.photo,
              titre: 'Photo',
              aide: 'Je lis la feuille, puis tu vérifies avec moi.\n.jpg, .png',
              action: vm.reprendreLaPhoto,
            ),
          ],
        ),
      ),
    ),
  ],
  piano: const PianoQuiMarche(taille: 236),
  etiquettes: [
    Etiquette(touche: 48, texte: 'Au répertoire', action: vm.auRepertoire),
    Etiquette(touche: 67, texte: 'Choisir un fichier', principale: true, action: vm.choisir),
  ],
  retour: vm.auRepertoire,
);

EcranTok _dejaLa(DejaLa e, ImportViewModel vm) => ecranSimple(
  nom: 'Morceau déjà ajouté',
  titre: TitreEcran(
    'Tu l’as déjà.',
    phrase:
        '« ${e.fiche.titre} » est dans ton répertoire. Je peux mettre ce fichier à la place.\n'
        'Tes prises restent si les notes n’ont pas changé.',
  ),
  etiquettes: [
    Etiquette(touche: 47, texte: 'Annuler', action: vm.auRepertoire),
    Etiquette(touche: 57, texte: 'Garder les deux', action: vm.garderLesDeux),
    Etiquette(touche: 69, texte: 'Remplacer', principale: true, action: vm.remplacer),
  ],
  retour: vm.auRepertoire,
);

EcranTok _jeLis(LectureEnCours e, ImportViewModel vm) => ecranSimple(
  nom: 'Lecture en cours',
  haut: 112,
  titre: TitreEcran(
    'Je lis.',
    taille: 120,
    phrase: switch (e.avancement) {
      (etape: 'photo', :final fait, :final total) =>
        'Page ${min(fait + 1, total)} sur $total. Tu peux aller boire un verre d’eau.',
      (etape: 'dessin', :final fait, :final total) =>
        'Je dessine la partition, $fait sur $total. Tu peux aller boire un verre d’eau.',
      _ => 'Je cherche les notes.',
    },
  ),
  details: [PartitionQuiSeLit(avancee: e.avancee, description: 'Partition en cours de lecture')],
  piano: null,
  etiquettes: [
    Etiquette(touche: 52, texte: 'Annuler', action: vm.annuler),
    Etiquette(touche: 67, texte: 'Continuer en fond', principale: true, action: vm.auRepertoire),
  ],
);

EcranTok _pret(MorceauPret e, ImportViewModel vm) => ecranSimple(
  nom: 'Morceau prêt',
  haut: 104,
  titre: const TitreEcran('C’est prêt.', taille: 120),
  details: [
    Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 48,
      children: [
        Pochette(forme: pochetteDe(e.fiche.id), taille: 300),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 24,
          children: [
            ChampsDuMorceau(
              titre: e.titre,
              compositeur: e.compositeur,
              onTitre: vm.ecrireTitre,
              onCompositeur: vm.ecrireCompositeur,
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 44,
              children: [
                _compte(e.fiche.mesures, 'mesure'),
                _compte(e.fiche.passages, 'passage'),
                _compte(e.fiche.mains, 'main'),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
  etiquettes: [
    Etiquette(touche: 50, texte: 'Ranger au répertoire', action: vm.ranger),
    // D'abord vérifier, ensuite jouer.
    if (e.fiche.doutes > 0 || e.fiche.surPapier) ...[
      Etiquette(touche: 60, texte: 'Jouer le passage 1', action: vm.jouer),
      Etiquette(
        touche: 71,
        texte: switch (e.fiche.doutes) {
          0 => 'Écouter en suivant la photo',
          1 => 'Vérifier le doute',
          final n => 'Vérifier les $n doutes',
        },
        principale: true,
        action: vm.verifier,
      ),
    ] else
      Etiquette(touche: 67, texte: 'Jouer le passage 1', principale: true, action: vm.jouer),
  ],
);

Widget _compte(int nombre, String mot) => MergeSemantics(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TexteTok('$nombre', ecriture: Ecriture.chiffre),
      TexteTok(nombre > 1 ? '${mot}s' : mot, ecriture: Ecriture.note),
    ],
  ),
);

EcranTok _rate(ImportRate e, ImportViewModel vm) =>
    e.echec.raison == RaisonEchec.photoIllisible ? _photoIllisible(e, vm) : _fichierRate(e, vm);

EcranTok _photoIllisible(ImportRate e, ImportViewModel vm) => ecranSimple(
  nom: 'Photo illisible',
  titre: TitreEcran(
    'Là, je ne vois rien.',
    phrase: '${e.echec.message}\nRien n’a été ajouté à ton répertoire.',
  ),
  details: const [PhotoFloue()],
  piano: const PianoQuiMarche(pose: Pose.rate, taille: 270),
  etiquettes: [
    Etiquette(touche: 47, texte: 'Au répertoire', action: vm.auRepertoire),
    Etiquette(touche: 57, texte: 'Choisir un fichier', action: vm.recommencer),
    Etiquette(
      touche: 69,
      texte: 'Reprendre la photo',
      principale: true,
      action: vm.reprendreLaPhoto,
    ),
  ],
  retour: vm.auRepertoire,
);

EcranTok _fichierRate(ImportRate e, ImportViewModel vm) => ecranSimple(
  nom: 'Import raté',
  titre: TitreEcran(
    'Ça ne passe pas.',
    phrase: '${e.echec.message}\nRien n’a été ajouté à ton répertoire.',
  ),
  piano: const PianoQuiMarche(pose: Pose.rate, taille: 270),
  etiquettes: [
    Etiquette(touche: 47, texte: 'Au répertoire', action: vm.auRepertoire),
    Etiquette(
      touche: 69,
      texte: 'Choisir un autre fichier',
      principale: true,
      action: vm.recommencer,
    ),
  ],
  retour: vm.auRepertoire,
);
