# Plan : mise à jour

- Domaine : `Version` se compare, `NouvelleVersion` dit quoi télécharger, `MiseAJour` est l'interface.
- Infra : `MiseAJourGithub` lit `releases/latest`. GitHub y donne l'empreinte SHA-256 de chaque fichier.
- `TelechargementVerifie` est extrait du module photo : même téléchargement, même contrôle, même nettoyage.
- L'installeur est lancé en silence avec `/relancer=1`, puis Tok se ferme. Inno Setup rouvre l'app.
- CI : `essayer.ps1` met à jour l'app pendant qu'elle est ouverte. Le job `publier` se lance à la main.

Risques : l'empreinte vient du même endroit que le fichier. Elle protège d'un fichier abîmé, pas d'un compte GitHub volé : seule une signature le ferait.
