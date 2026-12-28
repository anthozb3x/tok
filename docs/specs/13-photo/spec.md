# 13. Lecture de photo

## But

Lire une partition papier. Le module est à part et se télécharge à la première photo.

## Référence

Écrans `15` à `17`, `21`.

Chaque écran existe en code (`docs/design/html/`) et en image (`docs/design/ecrans/`).

## Exigences

- **PHO-01** Le module photo n'est pas dans l'installeur. L'app annonce sa vraie taille avant de le télécharger et demande l'accord.
- **PHO-02** Une fois installé, le module marche sans connexion.
- **PHO-03** On ajoute une ou plusieurs images (`.jpg`, `.png`), on les range et on en remplace une.
- **PHO-04** Une image trop petite, trop sombre ou floue est signalée avant la lecture.
- **PHO-05** `atelier lire-photo` produit un dossier de morceau normal, avec les doutes de la spec 11 et les images d'origine.
- **PHO-06** Les pages se suivent dans un seul morceau, avec des mesures numérotées à la suite.
- **PHO-07** Après la lecture, l'app propose d'abord de vérifier les doutes, puis d'écouter le morceau en suivant la photo.
- **PHO-08** Une photo illisible affiche « Là, je ne vois rien. », explique quoi changer et n'ajoute rien.
- **PHO-09** Un test lit une image propre de l'Ode à la joie, fabriquée à partir de Verovio, et retrouve au moins 95 % des hauteurs.

## Indications

- Moteur prévu : `homr` (AGPL-3.0). Il est lourd : modèles et dépendances Python. Garde-le dans son propre environnement, séparé de l'atelier de base.
- L'hébergement du module demande une décision humaine. Prépare le téléchargement depuis une adresse configurable et note le reste dans `docs/A_TESTER.md`.
