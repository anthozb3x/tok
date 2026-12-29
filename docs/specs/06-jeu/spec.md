# 06. Moteur de jeu

## But

Les règles du jeu, en Dart pur, testées avec des parties enregistrées.

## Exigences

- **JEU-01** Une `Seance` porte sur un passage, une main (droite, gauche, les deux), un mode (écouter, apprendre, prise) et un tempo.
- **JEU-02** Les notes qui commencent à moins de 0,02 noire d'écart forment un seul pas.
- **JEU-03** **Écouter** : toutes les notes du passage sont jouées au tempo, avec leur résonance.
- **JEU-04** **Apprendre** : la séance attend. Un pas est réussi quand toutes ses notes ont été jouées, dans n'importe quel ordre.
- **JEU-05** **Apprendre** : une note qui n'est pas attendue compte comme une erreur et donne les noms des notes à chercher. La séance ne recule pas.
- **JEU-06** **Apprendre** : rejouer une note du pas précédent moins de 120 ms après n'est pas une erreur.
- **JEU-07** **Apprendre** : l'autre main est jouée par Tok jusqu'au pas suivant.
- **JEU-08** **Prise** : un décompte d'une mesure précède le départ.
- **JEU-09** **Prise** : une note est juste si elle est jouée à moins de 240 ms de son heure, quel que soit le tempo. La note attendue la plus proche est choisie. Une même note ne compte qu'une fois.
- **JEU-10** **Prise** : une note non jouée dans sa fenêtre est ratée. Une note en trop est une erreur.
- **JEU-11** Une petite note jouée au bon endroit n'est jamais une erreur.
- **JEU-12** Score d'Apprendre : `100 * notes / (notes + erreurs)`, arrondi.
- **JEU-13** Score de Prise : `100 * (justes - 0,5 * erreurs) / notes`, arrondi, jamais sous 0.
- **JEU-14** Une prise à 80 % ou plus grave le passage et émet `PassageGrave`. À 79 %, non. Sur 15 notes sans erreur, il en faut 12.
- **JEU-15** Une prise gravée garde l'intensité de chaque note, pour dessiner le sillon.
- **JEU-16** Le tempo va de 40 à 120 %, par pas de 10. Il est à 70 % au départ. Il ne change pas pendant une prise.
- **JEU-17** Une pause, puis une reprise, gardent la position. En prise, la reprise passe par un nouveau décompte et repart du début du passage.
- **JEU-18** Si la main choisie ne joue pas dans le passage, la séance ne démarre pas et dit pourquoi.
- **JEU-19** Le moteur ne lit jamais l'heure du système : il reçoit une `Horloge`. Rejouer la même partie donne toujours le même résultat.
- **JEU-20** **Prise** : par défaut, elle attend la bonne note, sans décompte. Une note est juste si elle est trouvée sans se tromper. Avec « Prise au tempo », JEU-08 à JEU-10 et JEU-13 s'appliquent.

## Indications

- Ces règles viennent du prototype, qui a été testé. Garde les mêmes valeurs.
- Écris une partie parfaite, une partie avec erreurs et une partie en retard, sur l'Ode à la joie, et rejoue-les dans les tests.

## Hors sujet

Affichage, MIDI, son et sauvegarde. Les jeux « Sans filet », « Écho », « Trou de mémoire » et « L'usure » viendront après.
