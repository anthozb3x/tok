# Plan : moteur de jeu

- `Seance` reçoit une `Demande` (passage, mains, mode, tempo, mesure) et une `Horloge`. Chaque geste rend une liste d'`EvenementJeu` : pas de flux, pas de minuterie, donc rejouable à l'identique.
- `avancer()` est appelé par l'app à chaque image : il rend ce qui est arrivé depuis.
- Deux juges, `JugeApprendre` et `JugePrise`, décident si une note est juste. La séance s'occupe du temps et de l'autre main.
- `LigneDeTemps` relie l'heure à la partition, `Score` porte les deux formules et le seuil de 80 %.
- « Travailler la mesure 6 » est une séance sur une seule mesure : elle ne grave rien.

Risque : les bords des fenêtres (120, 240 ms), testés à la milliseconde.
