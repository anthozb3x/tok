# État

Une seule source de vérité. Statuts : `à faire`, `en cours`, `fait`, `bloqué`.
Prends la première spec `en cours`, sinon la première `à faire` dont les dépendances sont `fait`.

| Spec | Nom | Dépend de | Statut |
| --- | --- | --- | --- |
| 00 | Socle | | à faire |
| 01 | Design | 00 | à faire |
| 02 | Partition | 00 | à faire |
| 03 | Atelier | 00 | à faire |
| 04 | Peinture de la partition | 01, 03 | à faire |
| 05 | Matériel et son | 00 | à faire |
| 06 | Moteur de jeu | 02 | à faire |
| 07 | Écrans de jeu | 04, 05, 06 | à faire |
| 08 | Répertoire et import | 03, 07 | à faire |
| 09 | Progression | 06, 07 | à faire |
| 10 | Démarrage et réglages | 05, 07 | à faire |
| 11 | Contrôle et correction | 08 | à faire |
| 12 | Installation Windows | 08 | à faire |
| 13 | Lecture de photo | 11 | à faire |
| 14 | Finitions | 09, 10, 11 | à faire |
