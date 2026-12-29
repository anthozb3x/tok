import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Sillon;

import '../ecran_simple.dart';
import '../reglages/reglages_view_model.dart';
import '../textes.dart';
import 'controle_view_model.dart';
import 'correction_vue.dart';
import 'suivi_vue.dart';

/// Vérifier et corriger : écrans 18 et 19.
class ControleVue extends ConsumerStatefulWidget {
  const ControleVue({super.key});

  @override
  ConsumerState<ControleVue> createState() => _ControleVueState();
}

class _ControleVueState extends ConsumerState<ControleVue> with SingleTickerProviderStateMixin {
  late final Ticker _images = createTicker((_) {
    _vm.avancer();
    if (!_vm.ecoute) _images.stop();
  });

  ControleViewModel get _vm => ref.read(controleProvider.notifier);

  @override
  void dispose() {
    _images.dispose();
    super.dispose();
  }

  void _ecouter() => _lancer(_vm.ecouter);

  void _lancer(VoidCallback ecoute) {
    ecoute();
    if (!_images.isActive) _images.start();
  }

  @override
  Widget build(BuildContext context) => switch (ref.watch(controleProvider)) {
    ControleFerme() => const EcranTok(
      titre: 'Vérification',
      entete: EnteteTok(onglet: Onglet.repertoire),
    ),
    final Verification v when v.brouillon != null => correction(
      v,
      _vm,
      noms: ref.watch(reglagesProvider.select((r) => r.noms)),
    ),
    final Verification v => _verification(v),
    final SuiviDeLaPhoto s => suivi(s, _vm),
    final ControleFini f => _fini(f, _vm, suivre: () => _lancer(_vm.suivreLaPhoto)),
  };

  EcranTok _verification(Verification v) => ecranSimple(
    nom: 'Vérifier la mesure ${v.doute.mesure}',
    haut: 92,
    espace: 24,
    titre: TitreEcran(
      _question(v),
      dessus: 'Doute ${v.rang} sur ${v.total}, mesure ${v.doute.mesure}, ${_main(v.doute)}',
      taille: 88,
      phrase: v.message,
    ),
    details: [
      IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 24,
          children: [
            if (v.ouvert.photoDe(v.doute.mesure) case final photo?) _photo(photo),
            _lecture(v),
          ],
        ),
      ),
    ],
    piano: const PianoQuiMarche(taille: 206),
    clavier: ClavierDuJoueur(etats: {for (final h in v.tok) h.midi: EtatTouche.aJouer}),
    etiquettes: [
      Etiquette(touche: 40, texte: 'Au livre', action: _vm.quitter),
      Etiquette(touche: 47, texte: 'Écouter la mesure', action: _ecouter),
      Etiquette(touche: 57, texte: 'C’est bon comme ça', action: _vm.valider),
      Etiquette(touche: 69, texte: 'Corriger', principale: true, action: _vm.corriger),
    ],
    retour: _vm.quitter,
  );
}

String _main(Doute d) => d.main == Main.droite ? 'main droite' : 'main gauche';

/// La raison du doute, en une phrase.
String _question(Verification v) {
  final doute = v.doute;
  switch (doute.genre) {
    case GenreDeDoute.signale:
      return 'Une note sonne faux ?';
    case GenreDeDoute.alteration:
      return 'Cette altération m’étonne.';
    case GenreDeDoute.rythme:
      final (trouve, attendu) = (doute.trouve, doute.attendu);
      if (trouve == null || attendu == null) return 'Le rythme ne tombe pas juste.';
      final ecart = (attendu.valeur - trouve.valeur) / v.mesure.unTemps.valeur;
      return ecart > 0 ? 'Il manque ${_temps(ecart)}.' : 'Il y a ${_temps(-ecart)} en trop.';
  }
}

String _temps(double temps) => switch (temps) {
  0.25 => 'un quart de temps',
  0.5 => 'un demi-temps',
  1 => 'un temps',
  _ => '${decimal(temps)} temps',
};

Widget _photo(String photo) => CarteTok(
  largeur: 520,
  contenu: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 14,
    children: [
      const TexteTok('Ta photo', ecriture: Ecriture.titre),
      SizedBox(
        height: 240,
        width: 460,
        child: ImageDeFichier(photo, description: 'La page que tu as prise en photo'),
      ),
    ],
  ),
);

Widget _lecture(Verification v) {
  final doute = v.doute;
  final page = v.ouvert.dessins.pages.elementAtOrNull(v.passage.numero - 1);
  final (trouve, attendu) = (doute.trouve, doute.attendu);
  final unTemps = v.mesure.unTemps.valeur;
  return CarteTok(
    largeur: 520,
    contenu: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        const TexteTok('Ce que j’ai lu', ecriture: Ecriture.titre),
        if (page != null)
          SizedBox(
            height: 170,
            width: 460,
            child: PartitionDessinee(
              dessin: lireDessinVerovio(page),
              description: 'Mesure ${doute.mesure} telle que lue',
              mesureSeule: doute.mesure - v.passage.premiere,
              etats: {if (doute.note != null) doute.note!.valeur: EtatNote.douteuse},
              pas: [
                for (final n in v.ouvert.morceau.notesDe(v.passage))
                  if (n.mesure == doute.mesure && v.tok.contains(n.hauteur)) n.id.valeur,
              ].take(1).toList(),
            ),
          ),
        if (trouve != null && attendu != null)
          Row(
            spacing: 14,
            children: [
              BoitesDeTemps(trouves: trouve.valeur / unTemps, attendus: attendu.valeur / unTemps),
              Flexible(
                child: TexteTok(
                  '${decimal(trouve.valeur / unTemps)} temps '
                  'sur ${decimal(attendu.valeur / unTemps)}',
                  ecriture: Ecriture.fort,
                ),
              ),
            ],
          ),
      ],
    ),
  );
}

EcranTok _fini(ControleFini f, ControleViewModel vm, {required VoidCallback suivre}) => ecranSimple(
  nom: 'Tout est vérifié',
  titre: TitreEcran(
    'Tout est vérifié.',
    phrase: f.message ?? '« ${f.ouvert.morceau.titre} » est prêt à être gravé.',
  ),
  etiquettes: [
    if (f.ouvert.corrige)
      Etiquette(
        touche: 50,
        texte: 'Annuler la dernière correction',
        action: vm.annulerLaCorrection,
      ),
    if (f.ouvert.photos.isEmpty)
      Etiquette(touche: 69, texte: 'Au livre', principale: true, action: vm.quitter)
    else ...[
      Etiquette(touche: 62, texte: 'Au livre', action: vm.quitter),
      Etiquette(touche: 74, texte: 'Écouter en suivant la photo', principale: true, action: suivre),
    ],
  ],
  retour: vm.quitter,
);
