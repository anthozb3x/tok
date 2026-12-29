# Plan : progression

- `Disque` est l'agrégat : il décide si une prise remplace l'ancienne et quel passage vient ensuite.
- `DepotProgressionFichier` : un fichier par morceau dans `progression/`, et `temps.json` pour les minutes et le dernier morceau. Écriture par fichier provisoire, version 2, lecture de la version 1.
- `CompteurDeJeu` compte entre deux signes de vie, trente secondes au plus : l'inactivité ne compte pas.
- `fonctions/progres/` relit tout à chaque visite.

Risque : un fichier illisible. Il est renommé en `.abime`, et le répertoire l'annonce.
