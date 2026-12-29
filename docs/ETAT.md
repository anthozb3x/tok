# État

Une seule source de vérité. Statuts : `à faire`, `en cours`, `fait`, `bloqué`.
Prends la première spec `en cours`, sinon la première `à faire` dont les dépendances sont `fait`.

| Spec | Nom | Dépend de | Statut |
| --- | --- | --- | --- |
| 00 | Socle | | fait |
| 01 | Design | 00 | fait |
| 02 | Partition | 00 | fait |
| 03 | Atelier | 00 | fait |
| 04 | Peinture de la partition | 01, 03 | fait |
| 05 | Matériel et son | 00 | fait |
| 06 | Moteur de jeu | 02 | fait |
| 07 | Écrans de jeu | 04, 05, 06 | fait |
| 08 | Répertoire et import | 03, 07 | fait |
| 09 | Progression | 06, 07 | fait |
| 10 | Démarrage et réglages | 05, 07 | fait |
| 11 | Contrôle et correction | 08 | fait |
| 12 | Installation Windows | 08 | fait |
| 13 | Lecture de photo | 11 | fait |
| 14 | Finitions | 09, 10, 11 | fait |
| 15 | Mise à jour | 12 | fait |
| 16 | Langues | 10 | fait |
| 17 | Jeux | 06, 07, 09, 10, 11 | à faire |
| 18 | Éclats et pluie | 07, 10, 17 | à faire |
| 19 | Chemin | 07, 09, 10, 16, 18 | à faire |
| 20 | Missions et flamme | 09, 17, 18, 19 | à faire |
| 21 | D'une traite | 06, 07, 08, 09, 11 | en cours |
| 22 | Guide-moi | 07, 09, 11, 21 | en cours |
