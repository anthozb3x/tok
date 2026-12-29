import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';

/// Un composant de la galerie, dans tous ses états.
typedef Vitrine = ({Size taille, bool inverse, Widget enfant});

Vitrine _vitrine(double l, double h, Widget enfant, {bool inverse = false}) =>
    (taille: Size(l, h), inverse: inverse, enfant: enfant);

void _rien() {}
Sillon _sillon(int graine) => [for (var i = 0; i < 15; i++) ((i * 7 + graine * 5) % 10) / 10];
Widget _rangee(List<Widget> enfants) =>
    Row(mainAxisSize: MainAxisSize.min, spacing: 24, children: enfants);
Widget _pile(List<Widget> enfants) =>
    Column(mainAxisSize: MainAxisSize.min, spacing: 24, children: enfants);

/// Toutes les vitrines. Absente de l'app : elle sert aux tests d'image.
final galerie = <String, Vitrine>{
  'logo_tok': _vitrine(420, 120, _rangee(const [LogoTok(), LogoTok(taille: 200)])),
  'piano_qui_marche': _vitrine(
    1500,
    200,
    _rangee([for (final p in Pose.values) PianoQuiMarche(pose: p, taille: 180)]),
  ),
  'entete_tok': _vitrine(
    1440,
    300,
    _pile(const [
      EnteteTok(onglet: Onglet.morceau, tempo: 70, etatClavier: EtatClavier.connecte),
      EnteteTok(onglet: Onglet.reglages),
      EnteteTok(navigation: false, etatClavier: EtatClavier.trouve),
    ]),
  ),
  'clavier_dessine': _vitrine(
    1440,
    840,
    _pile(const [
      ClavierDessine(etats: {64: EtatTouche.aJouer, 66: EtatTouche.aJouer}, enfoncees: {48, 49}),
      ClavierDessine(
        plage: PlageDeTouches(53, 15),
        etats: {65: EtatTouche.aJouer, 69: EtatTouche.fausse, 70: EtatTouche.fausse},
        noms: {60: 'do', 62: 'ré', 65: 'fa', 68: 'la b'},
      ),
      ClavierDessine(eteint: true),
    ]),
  ),
  'etiquette': _vitrine(
    1440,
    420,
    const EcranTok(
      titre: 'Étiquettes',
      etiquettes: [
        Etiquette(touche: 40, texte: 'Page d’avant', action: _rien),
        Etiquette(touche: 47, texte: 'Page d’après', action: _rien),
        Etiquette(touche: 60, texte: 'Apprendre', principale: true, action: _rien),
      ],
    ),
  ),
  'note_qui_descend': _vitrine(
    800,
    300,
    const CouloirDeNotes(
      plage: PlageDeTouches(60, 8),
      notes: [
        NoteQuiDescend(touche: 60, position: 20, nom: 'do', aJouer: true),
        NoteQuiDescend(touche: 64, position: 100, nom: 'mi'),
        NoteQuiDescend(touche: 66, position: 180, nom: 'fa#'),
      ],
    ),
  ),
  'disque_dessine': _vitrine(
    1000,
    240,
    _rangee([
      const DisqueDessine(sillons: [null, null, null, null]),
      DisqueDessine(sillons: [_sillon(1), null, null, null]),
      DisqueDessine(sillons: [for (var i = 0; i < 4; i++) _sillon(i)]),
      DisqueDessine(sillons: [for (var i = 0; i < 12; i++) i < 9 ? _sillon(i) : null], taille: 100),
    ]),
  ),
  'livre_ouvert': _vitrine(
    1000,
    420,
    const LivreOuvert(gauche: TexteTok('Gauche'), droite: TexteTok('Droite')),
  ),
  'partition_dessinee': _vitrine(
    1000,
    500,
    PartitionDessinee(
      dessin: lireDessinVerovio(
        File('../../app/assets/morceaux/ode-a-la-joie/ruban/02.svg').readAsStringSync(),
      ),
      description: 'Passage 2',
      ruban: true,
      etats: {
        for (var i = 20; i < 25; i++) 'n$i': EtatNote.jouee,
        'n26': EtatNote.aJouer,
        'n27': EtatNote.ratee,
        'n28': EtatNote.douteuse,
      },
      pas: const ['n26'],
    ),
  ),
  'texte_tok': _vitrine(
    500,
    300,
    _pile([for (final e in Ecriture.values) TexteTok('Écriture ${e.name}', ecriture: e)]),
  ),
  'bac_de_disques': _vitrine(
    1200,
    320,
    BacDeDisques(
      nombre: 40,
      choisi: 1,
      pochette: (i) =>
          (titre: 'Morceau $i', forme: FormePochette.values[i % 6], sillons: [_sillon(i), null]),
      onChoix: (_) {},
    ),
  ),
  'carte_de_format': _vitrine(
    1100,
    340,
    _rangee([
      for (final f in FormatDeFichier.values)
        CarteDeFormat(format: f, titre: 'Format', aide: 'Une aide\n.${f.name}', action: _rien),
    ]),
  ),
  'cadre_en_pointilles': _vitrine(
    600,
    240,
    _rangee(const [
      CadreEnPointilles.vide(),
      CadreEnPointilles(rayon: 30, enfant: TexteTok('Une place')),
    ]),
  ),
  'partition_qui_se_lit': _vitrine(
    1300,
    340,
    const PartitionQuiSeLit(avancee: 0.6, description: 'Lecture en cours'),
  ),
  'boites_de_temps': _vitrine(
    600,
    240,
    _pile(const [
      BoitesDeTemps(trouves: 3.5, attendus: 4),
      BoitesDeTemps(trouves: 5, attendus: 4),
      BoitesDeTemps(trouves: 11, attendus: 12),
    ]),
  ),
  'mesure_a_modifier': _vitrine(
    1240,
    260,
    CarteTok(
      contenu: _rangee([
        for (final grave in [false, true])
          MesureAModifier(
            grave: grave,
            temps: 6,
            choisie: 1,
            onChoix: (_) {},
            notes: [
              (midi: grave ? 48 : 67, debut: 0, duree: 1, nom: 'a'),
              (midi: grave ? 54 : 78, debut: 1, duree: 1.5, nom: 'b'),
              (midi: null, debut: 2.5, duree: 0.5, nom: 'silence'),
              (midi: grave ? 36 : 60, debut: 3, duree: 0.25, nom: 'c'),
              (midi: grave ? 60 : 84, debut: 3.5, duree: 0.5, nom: 'd'),
              (midi: null, debut: 4, duree: 1, nom: 'silence'),
              (midi: grave ? 43 : 64, debut: 5, duree: 2, nom: 'e'),
            ],
          ),
      ]),
    ),
  ),
  'bouton_de_figure': _vitrine(
    640,
    180,
    CarteTok(
      contenu: _rangee([
        for (final (duree, nom) in [
          (4.0, 'Ronde'),
          (2.0, 'Blanche'),
          (1.0, 'Noire'),
          (0.5, 'Croche'),
        ])
          BoutonDeFigure(duree: duree, nom: nom, choisie: duree == 1, action: _rien),
      ]),
    ),
  ),
  'lunettes': _vitrine(1040, 260, _rangee(const [Lunettes(), Lunettes(avancee: 0.6)])),
  'photo_floue': _vitrine(460, 260, const PhotoFloue()),
  'rangee_de_pages': _vitrine(
    760,
    400,
    RangeeDePages(
      pages: const [
        PageDePhoto(titre: 'Page 1', image: '/absente'),
        PageDePhoto(titre: 'Page 2', image: '/absente'),
        PageDePhoto(titre: 'Page 3', image: '/absente', avertissement: 'trop sombre'),
      ],
      onDeplacer: (_, _) {},
      onRetirer: (_) {},
    ),
  ),
  'semaine_au_piano': _vitrine(
    620,
    320,
    const CarteTok(
      largeur: 600,
      contenu: SemaineAuPiano(
        jours: [
          (nom: 'lun.', minutes: 20, temps: '20 min'),
          (nom: 'mar.', minutes: 0, temps: '0 min'),
          (nom: 'mer.', minutes: 1, temps: '1 min'),
          (nom: 'jeu.', minutes: 60, temps: '60 min'),
        ],
      ),
    ),
  ),
  'ligne_de_morceau': _vitrine(
    520,
    160,
    CarteTok(
      largeur: 470,
      contenu: LigneDeMorceau(
        titre: 'Ode à la joie',
        detail: '1 passage sur 4',
        sillons: [_sillon(1), null],
        action: _rien,
      ),
    ),
  ),
  'menu_de_reglages': _vitrine(
    300,
    300,
    MenuDeReglages(
      titre: 'Réglages',
      pages: const ['Clavier', 'Son', 'Jeu'],
      ouverte: 1,
      onChoix: (_) {},
    ),
  ),
  'liste_de_textes': _vitrine(
    1200,
    260,
    const ListeDeTextes(
      hauteur: 160,
      textes: [(titre: 'Onest', texte: 'SIL Open Font License'), (titre: 'Tok', texte: 'AGPL-3.0')],
    ),
  ),
  'pochette': _vitrine(
    1320,
    230,
    _rangee([for (final f in FormePochette.values) Pochette(forme: f)]),
  ),
  'page_de_photo': _vitrine(
    520,
    340,
    _rangee(const [
      PageDePhoto(titre: 'Page 1', image: '/absente'),
      PageDePhoto(titre: 'Page 2', image: '/absente', avertissement: 'trop sombre'),
    ]),
  ),
  'prise_dessinee': _vitrine(
    1000,
    440,
    _rangee(const [PriseDessinee(sens: Axis.vertical), PriseDessinee(debranchee: true)]),
  ),
  'fond_de_sillons': _vitrine(600, 400, const FondDeSillons()),
  'ligne_de_reglage': _vitrine(
    900,
    260,
    const CarteTok(
      largeur: 820,
      marges: CarteTok.etroites,
      contenu: PileDeReglages(
        lignes: [
          LigneDeReglage(
            titre: 'Métronome',
            aide: 'Un clic à chaque temps',
            controle: Interrupteur(nom: 'Métronome', actif: true),
          ),
          LigneDeReglage(
            titre: 'Volume',
            controle: CurseurTok(nom: 'Volume', valeur: 0.7),
          ),
        ],
      ),
    ),
  ),
  'choix_segmente': _vitrine(
    600,
    140,
    const CarteTok(
      contenu: ChoixSegmente(nom: 'Mains', choix: ['Droite', 'Gauche', 'Les deux'], actif: 1),
    ),
  ),
  'interrupteur': _vitrine(
    260,
    120,
    _rangee(const [Interrupteur(nom: 'Oui', actif: true), Interrupteur(nom: 'Non', actif: false)]),
  ),
  'bouton_tok': _vitrine(
    700,
    120,
    _rangee(const [
      BoutonTok('Plein', style: StyleBouton.plein, action: _rien),
      BoutonTok('Clair', style: StyleBouton.clair, action: _rien),
      BoutonTok('Simple', action: _rien),
      BoutonTok.rond('Rond', icone: Text('+'), style: StyleBouton.plein, action: _rien),
    ]),
  ),
  'bouton_tok_inverse': _vitrine(
    400,
    120,
    _rangee(const [
      BoutonTok('Plein', style: StyleBouton.plein, action: _rien),
      BoutonTok('Simple', action: _rien),
    ]),
    inverse: true,
  ),
  'carte_tok': _vitrine(500, 200, const CarteTok(contenu: TexteTok('Une carte'))),
  'champ_texte': _vitrine(
    600,
    240,
    _pile(const [
      ChampTexte(libelle: 'Titre', valeur: 'Valse du dimanche', taille: 38),
      ChampTexte(libelle: 'Compositeur', valeur: 'À compléter'),
    ]),
  ),
  'curseur_tok': _vitrine(
    400,
    200,
    _pile(const [
      CurseurTok(nom: 'Zéro', valeur: 0),
      CurseurTok(nom: 'Volume', valeur: 0.7),
      CurseurTok(nom: 'Plein', valeur: 1),
    ]),
  ),
  'titre_ecran': _vitrine(
    1100,
    260,
    const TitreEcran('Joue la bonne note.', dessus: 'Mesure 12', phrase: 'Appuie sur ton clavier.'),
  ),
  'ecran_tok': _vitrine(
    1440,
    900,
    const EcranTok(
      titre: 'Bienvenue',
      entete: EnteteTok(navigation: false),
      haut: 132,
      contenu: TitreEcran(
        'Apprends un vrai morceau.',
        taille: 112,
        phrase: 'Passage par passage, sur ton clavier. Moi, je marche au tempo.',
      ),
      piano: PianoQuiMarche(pose: Pose.marche, taille: 500),
      pianoCentre: true,
      etiquettes: [Etiquette(touche: 83, texte: 'Commencer', principale: true, action: _rien)],
    ),
  ),
  'ecran_tok_inverse': _vitrine(
    1440,
    900,
    EcranTok(
      titre: 'Passage gravé',
      inverse: true,
      entete: const EnteteTok(onglet: Onglet.morceau, tempo: 70),
      contenu: _pile(const [
        TitreEcran('2 sur 4', taille: 92, note: 'passages gravés'),
        LivreOuvert(gauche: TexteTok('Passage 2'), droite: TexteTok('Partition')),
      ]),
      piano: const PianoQuiMarche(pose: Pose.saut),
      etiquettes: const [
        Etiquette(touche: 60, texte: 'Passage suivant', principale: true, action: _rien),
      ],
    ),
  ),
};
