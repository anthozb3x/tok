# 07. Écrans de jeu

## But

Le livre, l'écoute, le jeu, la pause, l'échec et la réussite, reliés au moteur.

## Référence

Écrans `04` à `11`.

Chaque écran existe en code (`docs/design/html/`) et en image (`docs/design/ecrans/`).

## Exigences

- **ECR-01** Le livre montre à gauche le passage, sa meilleure prise et le disque, à droite la partition du passage. On tourne les pages, avec une animation.
- **ECR-02** Les actions du livre sont sur les touches : page d'avant, page d'après, écouter, apprendre, prise, choix de la main. Jouer la touche ou cliquer l'étiquette fait la même chose.
- **ECR-03** En écoute, les touches et la partition suivent le son.
- **ECR-04** En jeu, les notes descendent vers leur touche. La note à jouer est pleine, les suivantes en contour. La partition suit en haut.
- **ECR-05** En jeu, le clavier zoome sur les notes du passage et affiche leur nom.
- **ECR-06** Une fausse note montre des hachures sur la touche, fait trébucher le piano et dit quelle note chercher.
- **ECR-07** La pause montre le tempo et la main, et propose de reprendre, de recommencer ou de revenir au livre.
- **ECR-08** Une prise ratée montre le score, les notes ratées en hachures et la mesure qui coince. Elle propose de travailler cette mesure ou de tout reprendre.
- **ECR-09** Une prise gravée passe l'écran en encre, trace le sillon et fait sauter le piano.
- **ECR-10** Quand le dernier passage est gravé, l'écran « Tout est gravé » montre le disque complet et le score de chaque passage.
- **ECR-11** Si le clavier est débranché en jeu, la séance se met en pause et l'écran dédié s'affiche. Le rebrancher permet de reprendre.
- **ECR-12** Échap met en pause, les flèches tournent les pages. Tout est faisable à la souris, au clavier du PC et au clavier MIDI.
- **ECR-13** Chaque écran correspond à son image de référence : mêmes textes, même disposition, mêmes tons.
- **ECR-14** Un test complet joue l'Ode à la joie, passage par passage, avec une partie enregistrée, jusqu'à « Tout est gravé ».
- **ECR-15** Une note qui descend touche le clavier exactement quand il faut la jouer.

## Indications

- Écouter, apprendre et prise partagent la même vue de jeu : seul l'état change. Ne fais pas trois écrans.
- Les étiquettes utilisent les touches 40, 47, 53, 60, 67 et 74 (numéros MIDI). Sur un clavier plus petit, prends les touches blanches disponibles.
- L'animation des notes suit l'horloge, dans la Vue. Le ViewModel ne change que sur les événements du moteur.
