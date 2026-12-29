import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Sillon;

import '../../version.dart';
import '../accueil/accueil_view_model.dart';
import '../clavier/clavier_view_model.dart';
import '../navigation/navigation_view_model.dart';
import '../services.dart';
import '../textes.dart';
import 'mise_a_jour_view_model.dart';
import 'reglages_view_model.dart';
import 'retard_view_model.dart';

/// Les réglages : écrans 23 à 26.
class ReglagesVue extends ConsumerWidget {
  const ReglagesVue({super.key, required this.page});

  final PageDeReglages page;

  @override
  Widget build(BuildContext context, WidgetRef ref) => EcranTok(
    titre: 'Réglages, ${page.titre}',
    entete: const EnteteTok(onglet: Onglet.reglages),
    haut: 112,
    contenu: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 60,
      children: [
        MenuDeReglages(
          titre: 'Réglages',
          pages: [for (final p in PageDeReglages.values) p.titre],
          ouverte: page.index,
          onChoix: (i) =>
              ref.read(navigationProvider.notifier).aller(LieuReglages(PageDeReglages.values[i])),
        ),
        CarteTok(
          largeur: 830,
          marges: CarteTok.etroites,
          contenu: PileDeReglages(
            lignes: switch (page) {
              PageDeReglages.clavier => _clavier(ref),
              PageDeReglages.son => _son(ref),
              PageDeReglages.jeu => _jeu(ref, immobile: MediaQuery.disableAnimationsOf(context)),
              PageDeReglages.aPropos => _aPropos(ref),
            },
          ),
        ),
      ],
    ),
    piano: const PianoQuiMarche(taille: 206),
  );
}

Widget _bouton(String texte, VoidCallback? action) =>
    BoutonTok(texte, style: StyleBouton.plein, action: action);

LigneDeReglage _bascule(
  String titre,
  String aide, {
  required bool actif,
  required ValueChanged<bool> onChange,
}) => LigneDeReglage(
  titre: titre,
  aide: aide,
  controle: Interrupteur(nom: titre, actif: actif, onChange: onChange),
);

List<Widget> _clavier(WidgetRef ref) {
  final reglages = ref.watch(reglagesProvider);
  final vm = ref.read(reglagesProvider.notifier);
  final claviers = ref.watch(claviersProvider);
  final accueil = ref.read(accueilProvider.notifier);
  final EtendueClavier(:grave, :aigue, :touches) = reglages.etendue;
  return [
    LigneDeReglage(
      titre: 'Clavier MIDI',
      aide: claviers.actif == null ? 'Rien n’est branché' : '${claviers.actif!.nom}, en USB',
      controle: _bouton(
        'Changer',
        claviers.claviers.length > 1
            ? ref.read(claviersProvider.notifier).changer
            : () => accueil.refaire(Etape.brancher),
      ),
    ),
    LigneDeReglage(
      titre: 'Touches',
      aide: '$touches, du ${grave.nom()} grave au ${aigue.nom()} aigu',
      controle: _bouton('Refaire le réglage', () => accueil.refaire(Etape.grave)),
    ),
    _bascule(
      'Clavier du PC',
      'Jouer avec les touches Q à M quand rien n’est branché',
      actif: reglages.clavierDuPc,
      onChange: (v) => vm.changer((r) => r.copie(clavierDuPc: v)),
    ),
    LigneDeReglage(
      titre: 'Retard',
      aide: switch (ref.watch(retardProvider)) {
        RetardInconnu() => 'Joue une touche, je mesure le temps avant le son',
        RetardAttendu() => 'Je t’écoute. Joue une touche.',
        RetardMesure(:final duree) =>
          '${(duree.inMicroseconds / 1000).ceil()} ms dans Tok, avant ta carte son',
      },
      controle: _bouton('Mesurer', ref.read(retardProvider.notifier).mesurer),
    ),
  ];
}

List<Widget> _son(WidgetRef ref) {
  final reglages = ref.watch(reglagesProvider);
  final vm = ref.read(reglagesProvider.notifier);
  final panne = ref.watch(preparationDuSonProvider).value?.message ?? '';
  final sorties = ref.read(sortieSonProvider).sorties;
  return [
    LigneDeReglage(
      titre: 'Qui fait le son ?',
      aide: 'Choisis ton piano s’il a déjà un bon son',
      controle: ChoixSegmente(
        nom: 'Source du son',
        choix: const ['Tok', 'Mon piano'],
        actif: reglages.sonDeTok ? 0 : 1,
        onChoix: (i) => vm.changer((r) => r.copie(sonDeTok: i == 0)),
      ),
    ),
    LigneDeReglage(
      titre: 'Piano à queue',
      aide: panne.isEmpty ? 'Yamaha C5, version légère' : panne,
    ),
    LigneDeReglage(
      titre: 'Volume',
      controle: CurseurTok(
        nom: 'Volume',
        valeur: reglages.volume,
        onChange: (v) => vm.changer((r) => r.copie(volume: v)),
      ),
    ),
    _bascule(
      'Métronome',
      'Un clic à chaque temps',
      actif: reglages.metronome,
      onChange: (v) => vm.changer((r) => r.copie(metronome: v)),
    ),
    LigneDeReglage(
      titre: 'Sortie',
      aide: 'Casque ou haut-parleurs',
      controle: BoutonTok(
        reglages.sortie ?? 'Celle du système',
        action: sorties.isEmpty ? null : () => vm.changer((r) => r.sortieSuivante(sorties)),
      ),
    ),
  ];
}

List<Widget> _jeu(WidgetRef ref, {required bool immobile}) {
  final reglages = ref.watch(reglagesProvider);
  final vm = ref.read(reglagesProvider.notifier);
  const tempos = [50, 70, 100];
  return [
    LigneDeReglage(
      titre: 'Nom des notes',
      aide: 'Écrit sur les touches et les notes',
      controle: ChoixSegmente(
        nom: 'Nom des notes',
        choix: const ['do ré mi', 'C D E', 'Aucun'],
        actif: reglages.noms.index,
        onChoix: (i) => vm.changer((r) => r.copie(noms: NomDesNotes.values[i])),
      ),
    ),
    LigneDeReglage(
      titre: 'Tempo de départ',
      aide: 'Pour chaque nouveau morceau ouvert',
      controle: ChoixSegmente(
        nom: 'Tempo de départ',
        choix: [for (final t in tempos) pourcent(t)],
        actif: tempos.indexOf(reglages.tempoDeDepart.pourcent),
        onChoix: (i) => vm.changer((r) => r.copie(tempoDeDepart: Vitesse(tempos[i]))),
      ),
    ),
    _bascule(
      'Décompte',
      'Une mesure pour rien, quand la musique n’attend pas',
      actif: reglages.decompte,
      onChange: (v) => vm.changer((r) => r.copie(decompte: v)),
    ),
    _bascule(
      'M’attendre',
      'Pour apprendre, la partition s’arrête tant que la note n’est pas jouée',
      actif: reglages.attendre,
      onChange: (v) => vm.changer((r) => r.copie(attendre: v)),
    ),
    _bascule(
      'Prise au tempo',
      'La musique n’attend plus : chaque note se joue à son heure',
      actif: reglages.priseAuTempo,
      onChange: (v) => vm.changer((r) => r.copie(priseAuTempo: v)),
    ),
    _bascule(
      'Moins d’animations',
      'Le piano reste assis, les notes ne glissent plus',
      actif: immobile,
      onChange: (v) => vm.changer((r) => r.copie(moinsDAnimations: v)),
    ),
  ];
}

List<Widget> _miseAJour(WidgetRef ref) {
  final etat = ref.watch(miseAJourVmProvider);
  final vm = ref.read(miseAJourVmProvider.notifier);
  final nouvelle = etat.nouvelle;
  final avancee = etat.avancee;
  return [
    if (nouvelle != null)
      LigneDeReglage(
        titre: 'Version ${nouvelle.version}',
        aide: avancee != null
            ? '${(avancee * 100).round()} %. Tok se fermera, puis se rouvrira tout seul'
            : etat.message ?? 'Tes morceaux, tes prises et tes réglages restent',
        controle: avancee != null
            ? BoutonTok('Annuler', action: vm.annuler)
            : _bouton('Mettre à jour', vm.mettreAJour),
      ),
    if (vm.possible)
      _bascule(
        'Mises à jour',
        'Au lancement, demander à GitHub s’il y a une nouvelle version',
        actif: ref.watch(reglagesProvider).chercherMisesAJour,
        onChange: (v) =>
            ref.read(reglagesProvider.notifier).changer((r) => r.copie(chercherMisesAJour: v)),
      ),
  ];
}

List<Widget> _aPropos(WidgetRef ref) {
  final ouvreur = ref.read(ouvreurProvider);
  return [
    ..._miseAJour(ref),
    LigneDeReglage(
      titre: 'Tok',
      aide: 'Version $versionDeTok. Open source, sans compte et sans serveur',
      controle: _bouton('Voir le code', () => ouvreur.adresse(adresseDuCode)),
    ),
    LigneDeReglage(
      titre: 'Tes données',
      aide: 'Morceaux et prises restent dans un dossier sur ton PC',
      controle: BoutonTok(
        'Ouvrir le dossier',
        action: () => ouvreur.dossier(ref.read(depotMorceauxProvider).dossier),
      ),
    ),
    const LigneDeReglage(
      titre: 'Son du piano',
      aide: 'Salamander Grand Piano, par Alexander Holm, CC-BY 3.0',
    ),
    const LigneDeReglage(titre: 'Dessin des partitions', aide: 'Verovio, LGPLv3'),
    const LigneDeReglage(
      titre: 'Lecture des photos',
      aide: 'homr, AGPL-3.0, dans un module à part',
    ),
    LigneDeReglage(
      titre: 'Licences',
      aide: 'Tout ce qui est livré avec Tok, et à qui on le doit',
      controle: BoutonTok(
        'Tout lire',
        action: () => ref.read(navigationProvider.notifier).aller(const LieuLicences()),
      ),
    ),
  ];
}
