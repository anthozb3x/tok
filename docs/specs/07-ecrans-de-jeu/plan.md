# Plan : écrans de jeu

- `fonctions/morceau/` : un seul ViewModel, et un état `MorceauPose` avec une `Phase` (livre, jeu, pause, bilan, gravée, tout gravé).
- Toutes les phases rendent le même `EcranTok` : le clavier zoome et l'écran passe en encre sans coupure.
- `SuiviDuJeu` traduit les événements du moteur en notes jouées, ratées, courantes et touches rayées.
- La Vue tient l'horloge des images : elle appelle `avancer()` et lit `position`. L'état ne change que sur un événement.
- Les services sont des fournisseurs Riverpod vides (`services.dart`), remplis par `composition/` ou par les tests.
- Domaine et dépôts du répertoire et de la progression écrits ici, parce que le livre en a besoin.

Risque : la touche qui lance le jeu compte comme une fausse note. Les gestes d'avant le départ sont ignorés.
