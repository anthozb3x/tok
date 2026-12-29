# 20. Missions et flamme

## But

Donner envie d'en faire un peu chaque jour. Demandé par le propriétaire le 2026-12-29. Cette spec ajoute les séries de jours que la 09 laissait hors sujet.

## Référence

Écrans `38` et `44`.

Chaque écran existe en code (`docs/design/html/`) et en image (`docs/design/ecrans/`).

## Exigences

### Les missions

- **MIS-01** Chaque jour, Tok propose trois missions courtes : une sur le chemin, une sur un morceau, une dans un jeu.
- **MIS-02** La mission du chemin est la prochaine étape de la piste la moins avancée. Si tout est acquis, c'est une étape à refaire.
- **MIS-03** La mission du morceau ravive le sillon pâli depuis le plus longtemps. Sans sillon pâli, elle grave le prochain passage du dernier morceau. Si tout est gravé, elle refait une prise.
- **MIS-04** La mission du jeu change chaque jour entre La pluie, Trou de mémoire et L'échauffement. Un jeu qui ne peut pas démarrer n'est jamais proposé.
- **MIS-05** Les missions sont fixées à leur premier affichage du jour et ne changent plus avant le lendemain. Si l'une devient impossible, par exemple après la suppression d'un morceau, elle est remplacée.
- **MIS-06** Une mission est faite quand son activité est terminée, réussie ou non : une prise, une étape, une averse, une manche ou un échauffement. Elle compte aussi si l'activité est lancée depuis un autre écran.
- **MIS-07** Une mission s'ouvre en un geste et ramène ensuite à la liste.
- **MIS-08** Les missions de la veille disparaissent sans remarque. Rien ne s'accumule.

### La flamme

- **FLA-01** Un jour compte pour la flamme avec une mission faite ou cinq minutes de jeu. Le nombre affiché est celui des jours comptés.
- **FLA-02** Tant que la journée n'est pas comptée, la flamme est en contour. Elle se remplit dès que le jour compte.
- **FLA-03** Un jour manqué ne casse rien : la flamme devient une braise. Jouer le lendemain la rallume, avec le même nombre plus un.
- **FLA-04** Deux jours manqués de suite éteignent la flamme. Elle repart de un au prochain jour compté.
- **FLA-05** La plus longue flamme reste affichée pour toujours.
- **FLA-06** Les jours sont ceux du calendrier. Un jour compte à la date où l'activité se termine. Si la date du système recule, la flamme ne perd ni ne gagne rien.
- **FLA-07** La flamme et son nombre sont dans l'entête. Les toucher ouvre les missions. L'écran montre aussi les sept derniers jours. Le lecteur d'écran dit le nombre et si le jour compte déjà.
- **FLA-08** Aucune notification, aucun message de reproche, aucun achat pour la garder.
- **FLA-09** Un réglage cache la flamme. Les jours continuent d'être comptés et les missions restent.
- **FLA-10** Les jours déjà joués avant cette version comptent, avec leurs minutes enregistrées.

## Indications

- La flamme se calcule à partir des jours, elle ne s'enregistre pas. Les minutes par jour existent déjà ; il manque les missions faites, avec leur date, et la plus longue flamme.
- La flamme est en encre ou en contour, comme une note à jouer ou à venir. Aucune autre couleur.
- Les règles de l'usure (spec 17) ne changent pas. Un sillon pâlit même si la flamme brûle.

## Hors sujet

Classement, amis, récompenses à collectionner, notifications du système.
