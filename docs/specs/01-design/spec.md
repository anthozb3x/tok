# 01. Design

## But

La marque de Tok sous forme de composants Flutter réutilisables, dans `tok_design`.

## Référence

`docs/design/README.md`, `docs/design/formes.json`, tous les écrans.

## Exigences

- **DES-01** Tous les tons de `docs/design/README.md` sont des constantes nommées. Aucune autre couleur n'apparaît dans `tok_design` ni dans `app`.
- **DES-02** Les styles de texte (titre d'écran, titre, corps, note) utilisent les deux polices de la marque.
- **DES-03** `PianoQuiMarche` affiche les 7 poses de `formes.json` et alterne `marche` et `pas` selon un tempo donné.
- **DES-04** Avec « moins d'animations », `PianoQuiMarche` reste sur `attend`.
- **DES-05** `ClavierDessine` affiche n'importe quelle étendue de touches, avec les états : normale, à jouer (pleine), enfoncée, fausse (hachures), éteinte, et un nom optionnel.
- **DES-06** `ClavierDessine` peut zoomer sur une plage de notes, avec une transition. Il montre au moins 15 touches blanches.
- **DES-07** `Etiquette` se place au-dessus d'une touche donnée, en version principale ou simple.
- **DES-08** `DisqueDessine` affiche N emplacements de sillon et trace les sillons gravés à partir de leurs données.
- **DES-09** Boutons, interrupteur, choix segmenté, curseur, carte et champ de texte existent, sont utilisables au clavier et ont un contour de focus visible.
- **DES-10** Chaque composant a un test d'image de référence.
- **DES-11** Le texte respecte un contraste d'au moins 4,5 pour 1.

## Indications

- `formes.json` contient des chemins SVG : écris un petit lecteur de chemins, testé, qui servira aussi à la spec 04.
- Les images de référence dépendent du système : génère-les et compare-les sur Linux seulement.
