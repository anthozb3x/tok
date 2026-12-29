# Plan : contrôle et correction

- L'atelier repère les doutes (`controle.py`) et applique les corrections (`correction.py`) dans le MusicXML. Deux commandes de plus : `corriger` et `annuler`.
- Avant chaque correction, la partition va dans `avant/`. Annuler la remet, avec ses doutes.
- Domaine : `Relecture` dit quel passage est retenu, `Brouillon` est la mesure pendant qu'on la corrige. Rien n'est écrit avant « Valider la mesure ».
- `fonctions/controle/` : un ViewModel, deux vues. Dans l'éditeur, toutes les touches sont des notes : les étiquettes se cliquent.
- Un test compare ce que montre le brouillon à ce que l'atelier écrit.

Risque : les `backup` d'une mesure à plusieurs voix. Ils sont recalés après chaque changement de durée.
