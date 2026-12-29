# 18. Éclats et pluie

## But

Rendre chaque note juste agréable à jouer, et apprendre à lire les notes en jouant. Demandé par le propriétaire le 2026-12-29.

- **Les éclats** : une note juste éclate en encre.
- **La pluie** : les notes du morceau tombent dans le désordre, à jouer avant qu'elles touchent le clavier.

## Référence

Écrans `27`, `35`, `36` et `37`.

Chaque écran existe en code (`docs/design/html/`) et en image (`docs/design/ecrans/`).

## Exigences

### Les éclats

- **ECL-01** Une note juste éclate en taches d'encre, là où elle touche le clavier, partout où l'utilisateur joue. Pas pendant l'écoute, ni pour les notes que Tok joue. Dans un accord, chaque note éclate.
- **ECL-02** Plus la touche est jouée fort, plus l'éclat est grand. Une note douce éclate aussi.
- **ECL-03** Une fausse note n'éclate jamais : elle garde ses hachures.
- **ECL-04** Les éclats passent derrière les notes à jouer. Ils ne couvrent jamais la partition, un texte ou une touche. Un éclat dure moins de 700 ms.
- **ECL-05** Une partie des taches reste sur le papier, en ton pâle, jusqu'à la fin de la séance. Leur nombre est limité : la dernière note reste aussi lisible que la première.
- **ECL-06** Une prise gravée montre sa tache en fond d'écran. La même prise donne toujours la même tache : elle se calcule avec l'intensité des notes, déjà enregistrée.
- **ECL-07** L'éclat ne retarde ni le son, ni le jugement.
- **ECL-08** Avec « moins d'animations », rien ne vole : la tache apparaît, c'est tout.
- **ECL-09** Un réglage du jeu coupe les éclats.

### La pluie

- **PLU-01** L'écran « Jeux » propose La pluie. Elle prend les notes du morceau ouvert, pour la main choisie, une à la fois et sans accord. LUD-02, LUD-04, LUD-05 et LUD-06 s'appliquent.
- **PLU-02** Il faut au moins trois notes différentes. Sinon, l'écran dit pourquoi.
- **PLU-03** Une partie a trois averses de vingt notes. La première montre le nom de la note, la deuxième son dessin sur la portée avec son nom, la troisième son dessin seul.
- **PLU-04** Pendant une averse, la touche à jouer n'est pas signalée. Le nom des touches est écrit, sauf à la troisième averse.
- **PLU-05** Trois notes au plus tombent en même temps, jamais deux fois la même. Jouer une note qui tombe la fait éclater, même si elle n'est pas la plus basse.
- **PLU-06** Une note arrivée au clavier n'arrête pas la partie. La pluie s'arrête, montre la touche et attend. La note compte comme manquée, puis la pluie reprend.
- **PLU-07** Une fausse touche montre ses hachures et coûte une erreur. Elle ne fait rien disparaître.
- **PLU-08** Une note met 6 secondes à tomber. Trois notes trouvées de suite la rendent 10 % plus rapide, une note manquée ou une erreur 20 % plus lente. Elle met toujours entre 3 et 10 secondes.
- **PLU-09** Les notes manquées ou trouvées après une erreur reviennent plus souvent dans la suite de la partie.
- **PLU-10** Le score d'une averse est `100 * trouvées sans erreur / 20`. À 80 % ou plus, l'averse suivante est proposée. En dessous, on refait la même.
- **PLU-11** La fin montre les notes trouvées, celles à revoir et le record du morceau. Le record est la dernière averse réussie et, à égalité, le meilleur score. Il est sauvegardé aussitôt.
- **PLU-12** Il n'y a ni vies, ni partie perdue.

## Indications

- Les règles de la pluie vont dans le domaine, avec l'horloge et le hasard reçus. L'éclat va dans `tok_design` et ne connaît que la touche et la force.
- `NotesLane` et `FallingNote` savent déjà faire tomber une note. Ajoute-leur le dessin sur la portée.
- Les nombres sont des choix de départ, à revoir avec un vrai clavier.
- Les éclats d'abord : ils sont utilisables seuls.

## Hors sujet

Couleurs, points, accords dans la pluie, partage de la tache en image.
