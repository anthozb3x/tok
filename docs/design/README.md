# Design

Les images de `ecrans/` sont la référence, en 1440 x 900. `formes.json` contient les chemins du piano (7 poses), du mot et des pochettes.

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
