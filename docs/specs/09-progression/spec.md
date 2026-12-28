# 09. Progression

## But

Garder les prises et montrer ce qui avance.

## Référence

Écran `22-progres`.

Chaque écran existe en code (`docs/design/html/`) et en image (`docs/design/ecrans/`).

## Exigences

- **PRO-01** Une prise gravée est sauvegardée aussitôt : score, main, intensité des notes et date.
- **PRO-02** Une nouvelle prise remplace l'ancienne si son score est égal ou meilleur. Sinon, la meilleure reste et l'app le dit.
- **PRO-03** Fermer l'app brutalement ne corrompt jamais la progression : l'écriture passe par un fichier temporaire.
- **PRO-04** Un fichier de progression illisible est mis de côté, pas effacé. L'app démarre et prévient.
- **PRO-05** Le format a une `version`. Un ancien format est converti.
- **PRO-06** Le temps de jeu de chaque jour est compté pendant l'écoute et le jeu, pas quand l'app est inactive.
- **PRO-07** L'écran Progrès montre le nombre de passages gravés, les minutes des 7 derniers jours et l'état de chaque morceau.
- **PRO-08** « Reprendre » ouvre le dernier morceau, au premier passage non gravé.
- **PRO-09** Sans aucune donnée, l'écran Progrès invite à jouer un premier passage.

## Hors sujet

Séries de jours, points, classement, synchronisation.
