# Plan : design

- `base/` : tons, typo, mesures et mouvements, encrage (écran inversé), lecteur de chemins SVG, hachures.
- `clavier/`, `commandes/`, `dessins/`, `ecran/` : les widgets du tableau du design, un fichier chacun.
- `outils/formes.py` écrit aussi `formes.g.dart` depuis `formes.json` : une seule source, aucune lecture au lancement.
- Le clavier parle en numéros MIDI. `GeometrieClavier` est le seul endroit qui sait où tombe une touche.
- `Ambiance` donne à tous les écrans le clavier du joueur et la navigation. `EcranTok` déclenche les étiquettes quand on joue leur touche.
- « Moins d'animations » passe par `MediaQuery.disableAnimations`, un seul interrupteur pour tout.
- Écrans dessinés pour 1440 x 900 : dans une fenêtre plus petite, contenu et piano rétrécissent ensemble.
- Galerie dans `test/galerie/`, comparée aux images de `test/images/` sous Linux.

Risques : rendu du texte différent selon le système (images Linux seulement), chevauchement des étiquettes (elles se poussent).
