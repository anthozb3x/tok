# 12. Installation Windows

## But

Une app qu'on installe et qui marche sans rien d'autre.

## Exigences

- **INS-01** L'atelier Python est livré avec l'app, sous forme d'exécutable. L'utilisateur n'a pas besoin de Python.
- **INS-02** La CI construit l'app complète et un installeur, puis lance l'atelier livré sur l'Ode à la joie pour prouver qu'il marche.
- **INS-03** L'app installée démarre sans connexion et sans droits d'administrateur.
- **INS-04** Mettre à jour l'app garde les morceaux, la progression et les réglages.
- **INS-05** Désinstaller retire l'app et laisse les données, en le disant.
- **INS-06** L'installeur contient les licences et les crédits.
- **INS-07** La taille de l'installeur est affichée par la CI et notée dans `docs/JOURNAL.md`.

## Indications

- Piste : PyInstaller en mode dossier (moins d'alertes d'antivirus que le fichier unique) et Inno Setup.
- L'alerte de Windows sur un éditeur inconnu est normale sans signature : note-la dans `docs/A_TESTER.md`.

## Hors sujet

Signature du code, magasin d'applications. La mise à jour automatique et la publication sont dans la spec 15.
