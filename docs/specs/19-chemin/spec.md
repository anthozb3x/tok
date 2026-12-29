# 19. Le chemin

## But

Apprendre ce qu'il y a autour des morceaux, en partant de zéro : lire, écouter, tenir le rythme, placer ses doigts. Demandé par le propriétaire le 2026-12-29.

Le chemin a quatre pistes : **Théorie**, **Rythme**, **Oreille** et **Technique**. Chaque piste a cinq niveaux, et chaque niveau trois étapes de deux à trois minutes.

## Référence

Écrans `38` à `43` et `45`.

Chaque écran existe en code (`docs/design/html/`) et en image (`docs/design/ecrans/`).

## Le programme

| Niveau | Théorie | Rythme | Oreille | Technique |
| --- | --- | --- | --- | --- |
| 1 | Le clavier : do à si, grave et aigu, touches noires | La pulsation, en noires | Plus haut ou plus bas | Cinq doigts, main droite |
| 2 | La clé de sol : du do au sol | Blanches et rondes | Retrouver une note parmi trois | Cinq doigts, main gauche |
| 3 | Noires, blanches, rondes, silences et mesure à quatre temps | Les silences | Refaire trois notes | Les deux mains ensemble |
| 4 | La clé de fa, les dièses et les bémols | Les croches | Refaire cinq notes | La gamme de do et le passage du pouce |
| 5 | La gamme majeure et les accords de do, fa et sol | La noire pointée et la croche | Majeur ou mineur | Les accords de trois notes |

## Exigences

### Le chemin

- **CHE-01** Un onglet « Chemin » s'ajoute à la navigation. Il montre les quatre pistes, leurs niveaux et l'étape à faire dans chacune.
- **CHE-02** Les pistes sont indépendantes. Dans une piste, une étape s'ouvre quand la précédente est acquise. Une étape fermée reste visible, avec son nom.
- **CHE-03** Une étape acquise le reste, et peut être refaite quand on veut.
- **CHE-04** « Je connais déjà » propose le test d'un niveau : dix questions prises dans ses étapes. À 90 % ou plus, le niveau est acquis. En dessous, rien n'est perdu.
- **CHE-05** L'avancement est sauvegardé aussitôt, avec les règles de PRO-03, PRO-04 et PRO-05.
- **CHE-06** Le temps passé sur le chemin compte dans les minutes de la semaine.
- **CHE-07** Tout le programme est livré avec l'app, sans réseau, en français et en anglais.

### Une étape

- **CHE-08** Une étape commence par montrer une seule idée nouvelle : deux phrases au plus, un dessin et un son. On peut la revoir à tout moment.
- **CHE-09** Puis viennent huit questions. On répond en jouant, jamais en tapant du texte.
- **CHE-10** Il y a cinq sortes de questions : trouver une touche, choisir entre deux ou trois réponses posées sur des touches, taper un rythme, refaire ce qu'on entend, jouer une suite de notes ou un accord.
- **CHE-11** Après une erreur, Tok montre la bonne réponse et explique en une phrase. La question revient à la fin de l'étape, et la première réponse compte.
- **CHE-12** L'étape est acquise à 80 % de premières réponses justes. En dessous, Tok propose de la refaire ou de revoir l'idée. Il n'y a ni vies, ni attente.
- **CHE-13** Les questions sont tirées au hasard dans l'étape, avec une graine reçue. Refaire une étape ne donne pas la même suite.
- **CHE-14** La pause, le clavier débranché, la souris et le clavier du PC marchent comme en jeu. Une étape demande au plus les touches du clavier réglé : elle se déplace d'une octave s'il le faut.

### Les pistes

- **CHE-15** **Théorie** : aucun mot n'est utilisé avant d'avoir été expliqué. Chaque idée se joue sur le clavier.
- **CHE-16** **Rythme** : on tape sur n'importe quelle touche, après un décompte. Tok juge l'écart entre deux frappes, pas l'heure exacte : être régulier mais en retard est juste. La tolérance est de 240 ms à 60 à la noire.
- **CHE-17** **Rythme** : le petit piano donne la pulsation avec ses pas. Elle s'entend aussi, et reste visible avec « moins d'animations ».
- **CHE-18** **Oreille** : la réponse n'est jamais visible avant d'avoir répondu. On peut réécouter autant qu'on veut, sans pénalité.
- **CHE-19** **Technique** : le numéro du doigt est écrit sur la note, de 1 pour le pouce à 5 pour l'auriculaire. Tok dit clairement qu'il ne voit pas les doigts et ne juge que les notes.
- **CHE-20** **Technique** : le morceau attend la bonne note. Tok montre si le jeu est régulier, sans en faire une condition.

### Les niveaux du pianiste

- **CHE-21** Chaque étape acquise et chaque passage gravé compte pour un « acquis ». Refaire la même chose n'en donne pas d'autre.
- **CHE-22** Le nombre d'acquis donne un rang, avec un mot de tempo : Largo dès le départ, Adagio à 3, Andante à 8, Moderato à 15, Allegro à 25, Vivace à 40, Presto à 60, Prestissimo à 90.
- **CHE-23** Un nouveau rang passe l'écran en encre, dit son nom et ce que le mot veut dire. Il n'interrompt jamais une étape ou une prise.
- **CHE-24** Un rang ne se perd jamais, même si un morceau est supprimé ou corrigé.

## Indications

- Le programme est un fichier de données, pas du code. Une étape décrit son idée et ses questions, et les cinq sortes de questions servent aux quatre pistes. Un test vérifie que chaque étape a un nom, une idée, des questions et une bonne réponse jouable.
- Le contenu demande une relecture par un professeur de piano : note-la dans `docs/A_TESTER.md`. En attendant, reste sur des notions que tous les manuels de début partagent.
- Le nouvel onglet change l'entête de tous les écrans. Les anciennes maquettes ne le montrent pas.
- L'étape de technique reprend la vue de jeu. La question d'oreille « refaire » est la base du jeu « Écho » annoncé par la spec 06.
- Construis d'abord une piste entière à un seul niveau, puis remplis le programme.

## Hors sujet

Vidéos, voix, vérification des doigts, microphone, contenu écrit par les utilisateurs, plus de cinq niveaux.
