# 17. Jeux

## But

Trois façons de rejouer un vrai morceau : l'apprendre par cœur, se chauffer les mains, l'entretenir. Demandé par le propriétaire le 2026-12-29.

- **Trou de mémoire** : les notes disparaissent, manche après manche.
- **L'échauffement** : trois minutes sur les mesures qui coincent.
- **L'usure** : un sillon pâlit avec les jours, le rejouer le ravive.

Chaque jeu part du morceau ouvert. Aucun ne retire ce qui est déjà gravé.

## Référence

Aucune maquette n'existe encore. Les écrans à dessiner sont dans les indications.

## Exigences

### Ce qui est commun

- **LUD-01** Le livre a une étiquette de plus, « Jeux ». Elle ouvre un écran qui propose Trou de mémoire et L'échauffement, une phrase pour chacun, et le retour au livre.
- **LUD-02** Un jeu qui ne peut pas démarrer reste visible et dit pourquoi, en une phrase.
- **LUD-03** Dans les deux jeux, le morceau attend la bonne note, même si « Prise au tempo » est allumé. JEU-02, JEU-04, JEU-06, JEU-07 et JEU-11 s'appliquent.
- **LUD-04** La pause, le clavier débranché et Échap marchent comme dans les autres modes. Tout est faisable à la souris, au clavier du PC et au clavier MIDI.
- **LUD-05** Le temps passé dans un jeu compte dans les minutes de la semaine.
- **LUD-06** Le hasard est reçu de l'extérieur, comme l'horloge : la même graine et la même partie donnent toujours le même résultat.

### Trou de mémoire

- **MEM-01** Le jeu porte sur un passage gravé, avec les mains de sa prise. Sinon, l'écran invite à graver le passage d'abord.
- **MEM-02** Il y a quatre manches. Elles cachent un quart, la moitié, les trois quarts, puis tous les pas du passage, arrondi au-dessus. Deux manches qui cacheraient les mêmes pas n'en font qu'une.
- **MEM-03** Les pas cachés sont tirés au hasard. Un pas caché le reste aux manches suivantes, et le premier pas du passage disparaît en dernier.
- **MEM-04** Rien ne trahit une note cachée : elle n'est ni sur la partition, ni dans la chute, ni signalée sur le clavier, ni dite par le lecteur d'écran. Sa place reste vide sur la portée, et la mesure garde sa largeur.
- **MEM-05** Une note cachée réapparaît sur la partition dès qu'elle est jouée juste.
- **MEM-06** Sur un pas caché, la première erreur dit seulement que ce n'est pas la bonne note. La deuxième montre et nomme les notes à chercher.
- **MEM-07** Une note cachée est trouvée si son pas est réussi sans erreur. Le score d'une manche est `100 * trouvées / cachées`, arrondi. Les notes visibles ne comptent pas.
- **MEM-08** À 80 % ou plus, la manche est réussie et la suivante est proposée. En dessous, la même manche recommence avec les mêmes trous, ou on réécoute le passage.
- **MEM-09** Réussir la dernière manche marque le passage « par cœur », avec les mains et la date. C'est sauvegardé aussitôt et visible dans le livre.
- **MEM-10** « Par cœur » ne change ni le score ni la prise gravée. Il disparaît si le sillon du passage est effacé, par exemple après une correction.
- **MEM-11** Un passage qui contient un doute à vérifier reste jouable, mais ne devient pas « par cœur ». L'app dit pourquoi, comme pour CTL-05.

### L'échauffement

- **ECH-01** Tok retient, pour chaque mesure et chaque main, le nombre de notes manquées la dernière fois qu'elle a été jouée en entier, en Apprendre ou en Prise. En Apprendre et en prise qui attend, une note est manquée si son pas a demandé plus d'un essai. En prise au tempo, si elle est ratée.
- **ECH-02** Ce suivi est sauvegardé avec la progression, même si la séance est quittée avant la fin. Une mesure rejouée sans faute n'est plus à revoir. Trou de mémoire n'y change rien.
- **ECH-03** L'échauffement choisit jusqu'à quatre mesures, chacune pour une seule main : d'abord celles qui ont le plus de notes manquées et, à égalité, la première du morceau.
- **ECH-04** S'il en manque, il complète au hasard avec des mesures des passages gravés, puis avec celles du premier passage à graver. Une mesure n'est jamais choisie deux fois pour la même main, et une mesure sans note à jouer ou avec un doute n'est jamais choisie.
- **ECH-05** Tok joue chaque mesure une fois au tempo visé. Puis l'utilisateur la répète en boucle, sans repasser par un écran.
- **ECH-06** Le tempo visé part de 50 % à chaque nouvelle mesure. Une répétition réussie l'augmente de 10, une répétition avec une erreur le baisse de 10. Il reste dans les bornes de JEU-16.
- **ECH-07** Le tempo de l'utilisateur est mesuré du premier au dernier pas de la mesure. Une répétition est réussie si elle est sans erreur et au moins aussi rapide que le tempo visé. Avec un seul pas, il suffit de ne pas se tromper.
- **ECH-08** Une répétition sans erreur mais trop lente ne change pas le tempo visé. Tok le dit sans parler d'échec.
- **ECH-09** Une mesure est finie après trois répétitions réussies, ou après six en tout. Trois répétitions réussies la retirent des mesures à revoir.
- **ECH-10** L'échauffement s'arrête quand les mesures sont finies, ou au bout de trois minutes, à la fin de la répétition en cours. La pause ne compte pas. On peut arrêter avant.
- **ECH-11** Le piano marche au tempo de l'utilisateur et trébuche sur une erreur. Avec « moins d'animations », il ne bouge pas.
- **ECH-12** L'écran de fin montre les mesures travaillées et, pour chacune, le tempo réussi le plus rapide. Il propose de passer à Apprendre ou à une prise. Rien n'est gravé et aucune note globale n'est donnée.

### L'usure

- **USU-01** Un sillon est net ou pâli. Il pâlit 3 jours après sa prise. S'il est ravivé, il tient 7 jours, puis 14, 30 et enfin 60 jours à chaque fois.
- **USU-02** Les jours sont ceux du calendrier. Si la date du système recule, le sillon reste net.
- **USU-03** Un sillon pâli est ravivé par une prise à 80 % ou plus, avec au moins les mains de la prise gravée, ou par la dernière manche réussie de Trou de mémoire.
- **USU-04** Une prise qui ravive sans battre la meilleure laisse la meilleure en place, comme le dit PRO-02. L'app annonce que le sillon est ravivé.
- **USU-05** Rejouer un sillon encore net ne change pas sa prochaine date : on ne gagne rien à recommencer dix fois le même jour. Une nouvelle meilleure prise non plus.
- **USU-06** L'usure n'enlève rien : le passage reste gravé, avec son score, son compte et « Tout est gravé ». Même après un an, un sillon n'est que pâli.
- **USU-07** Un sillon pâli est dessiné en pointillé sur le disque, dans le livre et dans Progrès. Le lecteur d'écran le dit aussi.
- **USU-08** Le livre dit quand le passage a été joué pour la dernière fois et s'il est à raviver. L'écran Progrès montre combien de sillons sont à raviver par morceau.
- **USU-09** Dans Progrès, « Raviver un passage » ouvre le livre au sillon pâli depuis le plus longtemps, tous morceaux confondus. « Reprendre » ne change pas. Sans sillon pâli, l'étiquette n'apparaît pas.
- **USU-10** Aucune notification, aucun rappel, aucun compte de jours manqués.
- **USU-11** Un réglage du jeu coupe l'usure. Tous les sillons redeviennent nets à l'écran. Les dates restent gardées : le rallumer reprend où on en était.
- **USU-12** Une ancienne progression s'ouvre sans perte : l'usure part de la date de chaque prise. Les clés déjà enregistrées ne changent pas.

## Indications

- **Maquettes d'abord.** Dessine-les en HTML dans `docs/design/html/`, avec leur image dans `ecrans/`, avant de coder : `27-jeux`, `28-trou-de-memoire`, `29-manche-finie`, `30-par-coeur`, `31-echauffement`, `32-echauffement-fini`, `33-a-raviver`. Reprends les composants existants.
- L'étiquette « Jeux » peut aller sur la touche 81. Vérifie sa place sur un petit clavier et à côté du piano.
- Le clavier de jeu ne nomme aujourd'hui que les touches noires utiles. Dans Trou de mémoire, cela trahirait une note cachée (MEM-04).
- `Session` sait déjà travailler une seule mesure, et `LearnJudge` sait déjà quelles notes ont demandé plusieurs essais. Pars de là, sans écrire un second moteur.
- L'usure se calcule à partir de deux données gardées avec le sillon : la date où il a été ravivé et le nombre de fois. « Pâli » n'est jamais enregistré.
- Les durées, les tempos et les seuils sont des choix de départ, à revoir avec de vrais utilisateurs. Chacun vit à un seul endroit, dans le domaine.
- Trois lots, dans cet ordre, chacun utilisable seul : Trou de mémoire, L'usure, L'échauffement.
- Mots proposés pour le glossaire :

| Mot de l'app | Dans le code | Sens |
| --- | --- | --- |
| Trou de mémoire | `MemoryGame` | Rejouer un passage dont les notes disparaissent |
| Manche | `Round` | Un tour de Trou de mémoire |
| Par cœur | `byHeart` | La dernière manche est réussie |
| Échauffement | `WarmUp` | Trois minutes sur les mesures à revoir |
| Répétition | `Repetition` | Une mesure jouée une fois dans l'échauffement |
| Usure | `Wear` | Ce que les jours font à un sillon |
| Pâli | `faded` | Un sillon à rejouer |
| Raviver | `refresh` | Rendre net un sillon pâli |

## Hors sujet

Points, pièces, classement, séries de jours. Les jeux « Sans filet » et « Écho », la lecture éclair et le mélange de passages. Un échauffement qui pioche dans plusieurs morceaux, les gammes et les numéros de doigts.
