# Plan : démarrage et réglages

- `Reglages` est un objet du domaine. `AppliquerReglages` rend un changement audible tout de suite, puis le dépôt l'écrit.
- `fonctions/accueil/` : quatre étapes, les mêmes au premier lancement et depuis les réglages.
- `fonctions/reglages/` : une vue, quatre pages. Le retard mesuré va de la touche à la carte son, tampon compris.
- Licences : celles que Flutter rassemble, plus les nôtres (sons, polices, Verovio, Python), déclarées au lancement.

Risque : la touche qui ouvre une étape y répond par erreur. Les gestes d'avant l'étape sont ignorés.
