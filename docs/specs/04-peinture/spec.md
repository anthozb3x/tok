# 04. Peinture de la partition

## But

Afficher une vraie partition dans Flutter et colorer une note en direct. C'est le point le plus risqué du projet.

## Référence

Écrans `04-le-livre`, `06-en-jeu`, `09-prise-ratee`.

Chaque écran existe en code (`docs/design/html/`) et en image (`docs/design/ecrans/`).

## Exigences

- **PEI-01** Un SVG de Verovio est converti en liste de dessin, une seule fois : chemins, transformations, traits et `id` de note.
- **PEI-02** Tous les types d'éléments produits par Verovio pour les morceaux d'exemple sont gérés. Un élément inconnu est signalé, pas ignoré en silence.
- **PEI-03** `PartitionDessinee` peint le ruban et la page. Le rendu de l'Ode à la joie correspond à une image de référence validée.
- **PEI-04** Une note peut être : à venir, à jouer, jouée, ratée ou douteuse. Changer l'état d'une note ne reconvertit pas le SVG.
- **PEI-05** Une surbrillance suit le pas en cours, avec une transition courte.
- **PEI-06** Une note liée se colore en entier.
- **PEI-07** Peindre un ruban de 17 notes avec un changement d'état prend moins de 8 ms en moyenne sur la machine de test.
- **PEI-08** La partition a une description pour les lecteurs d'écran.

## Indications

- Compare ton image à un rendu du même SVG par un autre outil (par exemple `cairosvg` en Python) avant de la valider comme référence.
- Verovio place les symboles avec `use` et `defs`, et les textes (tempo) avec `text`.
