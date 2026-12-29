# Plan : matériel et son

- Domaine : `Geste` (note ou pédale), ports `SourceNotes`, `PriseMidi`, `SortieSon`, et `Instrument` qui gère pédale, autre main et « Mon piano ».
- MIDI : `flutter_midi_command` 1.4.0 (BSD-3), transport USB seulement. Les flux sont synchrones : la note part vers le son dans le même tour de boucle.
- Son : `flutter_soloud` 5.6.1 (MIT), tampon de 256 échantillons, 64 voix. Les OGG restent compressés en mémoire et se décodent en jouant : 13 Mo au lieu de 340.
- Banque : `outils/sons.py` tire 30 notes en 4 forces de Salamander V3.
- Réglages : `reglages.json`, écrit par un fichier provisoire. Créés ici parce que le choix du clavier doit être gardé.

Risques : le retard réel dépend de la carte son (à mesurer), et un clavier pris par une autre app ne s'ouvre pas.
