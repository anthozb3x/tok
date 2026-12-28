# 10. Démarrage et réglages

## But

Le premier lancement et les préférences.

## Référence

Écrans `01` à `03`, `23` à `26`.

Chaque écran existe en code (`docs/design/html/`) et en image (`docs/design/ecrans/`).

## Exigences

- **REG-01** Au premier lancement : bienvenue, brancher le clavier, régler le clavier, puis répertoire. Chaque étape peut être passée.
- **REG-02** Le réglage demande la touche la plus grave, puis la plus aiguë, et en déduit l'étendue du clavier. L'app n'affiche que ces touches.
- **REG-03** Si un morceau dépasse l'étendue du clavier, l'app prévient avant de jouer.
- **REG-04** Réglages du clavier : clavier utilisé, refaire le réglage, clavier du PC, mesure du retard.
- **REG-05** Réglages du son : Tok ou mon piano, volume, métronome, sortie audio.
- **REG-06** Réglages du jeu : nom des notes (do ré mi, C D E, aucun), tempo de départ, décompte, attendre ou non en mode Apprendre, moins d'animations.
- **REG-07** À propos : version, lien vers le code, dossier des données, crédits et licences de tout ce qui est livré.
- **REG-08** Un changement s'applique tout de suite et reste après un redémarrage.
- **REG-09** « Moins d'animations » suit le réglage du système tant que l'utilisateur n'a rien choisi.

## Indications

- Le Bluetooth est dans l'image des réglages. S'il n'est pas fiable sous Windows, retire l'interrupteur et note-le dans `docs/DECISIONS.md`.
