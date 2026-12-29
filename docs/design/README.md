# Design

| Dossier | Contenu | Pour quoi |
| --- | --- | --- |
| `html/NN-nom.html` | Les 45 écrans, à ouvrir dans un navigateur | **À traduire en Flutter** : composition, textes, navigation |
| `html/composants.js` | Les composants partagés par les écrans | À traduire une seule fois, dans `tok_design` |
| `html/tok.css` | Les tons, la typo et les mesures | À traduire une seule fois, dans `tok_design` |
| `ecrans/NN-nom.png` | Les mêmes écrans en image | Vérifier le résultat |
| `formes.json` | Les chemins du piano (7 poses), du mot, des pochettes et de la clé | Dessiner sans rien redessiner à la main |

`html/formes.js` est généré par `python tools/shapes.py`.

## Un composant, un widget

Chaque composant des maquettes devient **un seul** widget public de `tok_design`. Un écran ne fait que les assembler.

| Maquette | Widget | Paramètres |
| --- | --- | --- |
| `body`, `main` | `TokScreen` | entête, contenu, piano, étiquettes, clavier, inversé |
| `tok-entete` | `TokHeader` | onglet, état du clavier, tempo, navigation visible |
| `tok-logo` | `TokLogo` | taille |
| `tok-clavier` | `DrawnKeyboard` | première touche, nombre, états, noms, éteint |
| `tok-etiquette` | `KeyLabel` | touche, texte, principale, action |
| `tok-note` | `FallingNote` | touche, position, à jouer |
| `tok-piano` | `WalkingPiano` | pose, tempo, taille |
| `tok-disque` | `DrawnDisc` | sillons, nombre d'emplacements |
| `tok-livre` | `OpenBook` | page de gauche, page de droite |
| `tok-partition` | `DrawnSheet` | dessin de Verovio, états des notes (spec 04) |
| `tok-pochette` | `Sleeve` | forme |
| `tok-feuille` | `PhotoPage` | image, avertissement |
| `tok-prise` | `DrawnTake` | sens, débranchée |
| `tok-sillons` | `GrooveBackground` | |
| `tok-reglage` | `SettingLine` | titre, aide, contrôle |
| `tok-segment` | `SegmentedChoice` | choix, actif |
| `tok-interrupteur` | `Toggle` | actif |
| `.bouton` | `TokButton` | plein, clair, simple, rond |
| `.carte` | `TokCard` | contenu, marges |
| `.champ` | `TokTextField` | libellé, valeur |
| `.curseur` | `TokCursor` | valeur |
| `.entete-ecran` | `ScreenTitle` | titre, phrase, taille |
| `h2`, `.chiffre`, `.petit`, `.fort` | `TokText` | texte, écriture, taille |
| écran 13, rangée de pochettes | `DiscCrate` | nombre, pochette, choisi |
| écran 14, `a.carte` | `FormatCard` | format, titre, aide, action |
| écrans 12 et 14, `dashed` | `DashedFrame` | contenu, rayon, ton |
| écran 18, les quatre carrés | `BeatBoxes` | trouvés, attendus |
| écran 19, la portée | `EditableMeasure` | notes, choisie, temps, grave |
| écran 19, les durées | `FigureButton` | durée, nom, choisie |
| `tok-semaine` | `PianoWeek` | jours |
| écran 22, « Tes morceaux » | `PieceLine` | titre, détail, sillons, action |
| `.menu-reglages` | `SettingsMenu` | titre, pages, ouverte |
| aucun, les licences | `TextList` | textes, hauteur |
| écran 15, les deux disques | `Glasses` | avancée |
| écran 16, la rangée | `PageRow` | pages, déplacer, retirer |
| écran 21, les vagues | `BlurryPhoto` | |
| écran 17, partition et piano | `SheetBeingRead` | avancée |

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

## Les écrans des jeux

Les écrans 27 à 34 sont ceux de la spec 17, pas encore codée. Les maquettes ajoutent ces paramètres aux widgets existants :

| Maquette | Paramètre | Sens |
| --- | --- | --- |
| `tok-partition` | `cachees` | Les notes à trouver de mémoire : leur place reste vide |
| `tok-disque`, `tok-livre` | `palis` | Les sillons à raviver, en pointillé |
| `tok-livre` | `mention` | « Par cœur » ou « Joué il y a 9 jours », sous la main |

Ce qui n'a pas d'image reprend une forme qui existe déjà :

- Manche ratée : l'écran 09, avec « Refaire la manche 2 » en action principale et « Réécouter » à côté.
- Jeu impossible (écran 27) : la ligne en gras de sa carte dit pourquoi, par exemple « Grave d'abord ce passage ». Son étiquette n'est plus pleine.
- Deuxième erreur sur une note cachée (écran 28) : la note apparaît sur la portée et sur sa touche, et la phrase la nomme.
- Couper l'usure, les éclats ou la flamme : une ligne de plus pour chacun dans l'écran 25.

La troisième carte de l'écran 27, « La pluie », arrive avec la spec 18.

## Les écrans du chemin

Les écrans 35 à 37 sont ceux de la spec 18, 38 à 43 et 45 ceux de la 19, 44 celui de la 20. Rien n'est codé. L'onglet « Chemin » et la flamme de l'entête iront sur tous les écrans, même si les maquettes plus anciennes ne les montrent pas.

| Maquette | Widget à créer | Paramètres |
| --- | --- | --- |
| `tok-eclat` | `InkBurst` | touche, force, graine, reste |
| `tok-piste` | `TrackLine` | nom, niveau, étape, détail |
| `tok-flamme` | `Flame` | taille, vide |
| `tok-note` avec `portee` | `FallingNote`, à compléter | degré sur la portée |
| `tok-entete` avec `chemin` et `flamme` | `TokHeader`, à compléter | jours, jour compté |

Ce qui n'a pas d'image reprend une forme qui existe déjà :

- Averse ratée ou étape à refaire : l'écran 37 ou 43, avec « Presque. » et « Refaire » en action principale.
- Mauvaise réponse dans une étape : la bonne touche devient pleine, et l'explication remplace la phrase sous le titre.
- Test d'un niveau : les écrans 39 à 42, avec « Question 4 sur 10 ».
- Braise : la flamme en contour, avec « Rejoue aujourd'hui pour la rallumer ».
- Note dessinée sans son nom : la carte de l'écran 36, sans le texte.
