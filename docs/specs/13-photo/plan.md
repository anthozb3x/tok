# Plan : lecture de photo

- Le moteur est `homr` 1.0.0 (AGPL-3.0), sans carte graphique. Avec Python et ses modèles, il pèse **286 Mo** compressé sous Windows, 355 sous Linux.
- `atelier/photo/lecteur.py` est le programme du module, dans son propre environnement. `outils/module_photo.py` le construit, l'essaie sur l'Ode et note sa taille et son empreinte.
- `atelier lire-photo` lance le module, met les pages bout à bout, cherche les doutes et garde les photos.
- `ModulePhotoTelecharge` : téléchargement après accord, empreinte vérifiée, dossier nommé seulement quand il est complet. L'adresse est dans `app/assets/module_photo.json`, ou dans la variable `TOK_MODULE_PHOTO` pour essayer.
- L'app examine chaque image avant de lire : taille, lumière du papier, raideur des bords.

Risques : les vraies photos de travers ou froissées, à essayer par un humain, et l'hébergement du module.
