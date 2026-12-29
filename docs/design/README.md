# Design

| Dossier | Contenu | Pour quoi |
| --- | --- | --- |
| `html/NN-nom.html` | Les 26 écrans, à ouvrir dans un navigateur | **À traduire en Flutter** : composition, textes, navigation |
| `html/composants.js` | Les composants partagés par les écrans | À traduire une seule fois, dans `tok_design` |
| `html/tok.css` | Les tons, la typo et les mesures | À traduire une seule fois, dans `tok_design` |
| `ecrans/NN-nom.png` | Les mêmes écrans en image | Vérifier le résultat |
| `formes.json` | Les chemins du piano (7 poses), du mot, des pochettes et de la clé | Dessiner sans rien redessiner à la main |

`html/formes.js` est généré par `python outils/formes.py`.

## Un composant, un widget

Chaque composant des maquettes devient **un seul** widget public de `tok_design`. Un écran ne fait que les assembler.

| Maquette | Widget | Paramètres |
| --- | --- | --- |
| `body`, `main` | `EcranTok` | entête, contenu, piano, étiquettes, clavier, inversé |
| `tok-entete` | `EnteteTok` | onglet, état du clavier, tempo, navigation visible |
| `tok-logo` | `LogoTok` | taille |
| `tok-clavier` | `ClavierDessine` | première touche, nombre, états, noms, éteint |
| `tok-etiquette` | `Etiquette` | touche, texte, principale, action |
| `tok-note` | `NoteQuiDescend` | touche, position, à jouer |
| `tok-piano` | `PianoQuiMarche` | pose, tempo, taille |
| `tok-disque` | `DisqueDessine` | sillons, nombre d'emplacements |
| `tok-livre` | `LivreOuvert` | page de gauche, page de droite |
| `tok-partition` | `PartitionDessinee` | dessin de Verovio, états des notes (spec 04) |
| `tok-pochette` | `Pochette` | forme |
| `tok-feuille` | `PageDePhoto` | image, avertissement |
| `tok-prise` | `PriseDessinee` | sens, débranchée |
| `tok-sillons` | `FondDeSillons` | |
| `tok-reglage` | `LigneDeReglage` | titre, aide, contrôle |
| `tok-segment` | `ChoixSegmente` | choix, actif |
| `tok-interrupteur` | `Interrupteur` | actif |
| `.bouton` | `BoutonTok` | plein, clair, simple, rond |
| `.carte` | `CarteTok` | contenu, marges |
| `.champ` | `ChampTexte` | libellé, valeur |
| `.curseur` | `CurseurTok` | valeur |
| `.entete-ecran` | `TitreEcran` | titre, phrase, taille |
| `h2`, `.chiffre`, `.petit`, `.fort` | `TexteTok` | texte, écriture, taille |
| écran 13, rangée de pochettes | `BacDeDisques` | nombre, pochette, choisi |
| écran 14, `a.carte` | `CarteDeFormat` | format, titre, aide, action |
| écrans 12 et 14, `dashed` | `CadreEnPointilles` | contenu, rayon, ton |
| écran 18, les quatre carrés | `BoitesDeTemps` | trouvés, attendus |
| écran 19, la portée | `MesureAModifier` | notes, choisie, temps, grave |
| écran 19, les durées | `BoutonDeFigure` | durée, nom, choisie |
| écran 22, « Cette semaine » | `SemaineAuPiano` | jours |
| écran 22, « Tes morceaux » | `LigneDeMorceau` | titre, détail, sillons, action |
| `.menu-reglages` | `MenuDeReglages` | titre, pages, ouverte |
| aucun, les licences | `ListeDeTextes` | textes, hauteur |
| écran 15, les deux disques | `Lunettes` | avancée |
| écran 16, la rangée | `RangeeDePages` | pages, déplacer, retirer |
| écran 21, les vagues | `PhotoFloue` | |
| écran 17, partition et piano | `PartitionQuiSeLit` | avancée |

## Traduire un écran

1. Lis son HTML : il ne contient que la composition.
2. Assemble les widgets du tableau. S'il en manque un, ajoute-le à `tok_design` et à ce tableau, puis utilise-le.
3. Une valeur qui revient deux fois devient une constante des tons, des mesures ou de la typo.
4. Adapte la disposition aux autres tailles de fenêtre (spec 14).
5. Compare ton rendu à l'image.

La partition des maquettes est un dessin simplifié : dans l'app, elle vient de Verovio. Les chiffres et les morceaux affichés sont des exemples. `[TAILLE]` est à remplacer par la vraie taille du module photo.

## Tons

| Nom | Valeur | Usage |
| --- | --- | --- |
| Papier | `#EFEBDD` | Fond |
| Encre | `#111113` | Texte, piano, note à jouer |
| Papier clair | `#FBF9F2` | Pages, cartes, touches blanches |
| Papier sombre | `#CFC9B7` | Éteint, surligné |
| Lit du clavier | `#B9B29E` | Fond derrière les touches |
| Texte doux | `#4A4842` | Texte secondaire sur papier |
| Déjà joué | `#A8A290` | Notes passées |
| Portée | `#8F8B7E` | Lignes de la partition |
| Touche éteinte | `#DDD7C5` | Clavier débranché |

La prise gravée inverse l'écran : fond encre, texte papier, sillons `#3A3A3E`.

## La forme donne l'info

- Note à jouer : pleine. Note à venir : contour de 4 px. Fausse note : hachures à 45°.

## Typo

- Titres : Bricolage Grotesque 800, approche -0.035em, interligne 0.95. 104 à 120 px pour un titre d'écran.
- Interface : Onest 500 à 600, 15 à 20 px.
- Les deux polices sont sous licence OFL et doivent être livrées dans l'app.

## Le clavier

- Il est en bas de tous les écrans, 196 px de haut : 36 touches blanches pour 61 touches.
- Les actions d'un écran sont des étiquettes posées sur des touches : jouer la touche déclenche l'action.
- En jeu, il zoome sur les notes du passage.

## Le piano qui marche

| Pose | Quand |
| --- | --- |
| `attend` | Repos |
| `marche` et `pas`, en alternance | Il apprend, au tempo |
| `court` | Prise au tempo |
| `saut` | Passage gravé |
| `rate` | Fausse note, échec |
| `dodo` | Aucun clavier |

Avec « Moins d'animations », ou si le système le demande, il reste sur `attend`.

## Mouvements

| Quoi | Durée | Courbe |
| --- | --- | --- |
| Tourner une page | 780 ms, rotation autour de la reliure | `ease-in-out` |
| Zoom du clavier vers le passage | 900 ms | `cubic-bezier(0.7, 0, 0.2, 1)` |
| Passage de l'écran en encre | 600 ms | `ease` |
| Touche enfoncée | 120 ms, descend de 6 px | `cubic-bezier(0.3, 1.6, 0.5, 1)` |
| Surbrillance de la partition | 300 ms | `cubic-bezier(0.3, 1.3, 0.6, 1)` |
| Tracé d'un sillon | 1 800 ms, un tour de disque | linéaire |
| Vague du clavier après une prise gravée | 1 200 ms, décalée de 34 ms par touche | `ease-in-out` |

Avec « moins d'animations », chaque changement est immédiat.
