# 22. Guide-moi

## But

Apprendre un morceau du début à la fin sans choisir la suite à chaque fois. Demandé par le propriétaire le 2026-12-29 : aujourd'hui, il faut changer de main et de page à la main après chaque passage.

Pour chaque passage : main droite, main gauche, puis les deux ensemble. Quand c'est réussi, Tok passe tout seul à la suite. À la fin, on joue le morceau d'une traite.

## Référence

Aucune maquette pour l'instant. Le jeu reprend les écrans 05, 06, 09 et 10.

## Exigences

- **GUI-01** Le livre a une action « Guide-moi ». Elle démarre à la première étape qui n'est pas réussie, où que soit ouvert le livre.
- **GUI-02** Un passage a trois étapes, dans cet ordre : main droite, main gauche, les deux mains. Si une seule main y joue, il n'a qu'une étape. Un passage sans note est sauté.
- **GUI-03** Une étape est une prise, avec les mêmes règles et les mêmes réglages. Elle est réussie à 80 % ou plus, comme pour graver.
- **GUI-04** La première fois qu'on arrive sur un passage, Tok le joue une fois. On peut passer l'écoute.
- **GUI-05** Une étape réussie montre son score, puis la suivante démarre seule après trois secondes, sans rien cliquer. Une action permet de partir tout de suite, une autre de rester.
- **GUI-06** Une étape ratée ne passe jamais à la suite toute seule. L'écran propose de la refaire, de travailler la mesure qui coince ou de passer quand même.
- **GUI-07** Le disque garde la meilleure prise de chaque main et des deux ensemble, séparément. Une prise à deux mains réussie valide les trois étapes du passage.
- **GUI-08** Le livre montre, pour le passage ouvert, les étapes réussies. Le disque et « Tout est gravé » ne changent pas de règle : un passage est gravé dès qu'une prise est réussie.
- **GUI-09** Une ancienne progression s'ouvre sans perte : sa prise compte pour la main avec laquelle elle a été jouée.
- **GUI-10** Un passage avec un doute à vérifier se joue, mais son étape n'est pas validée. Tok le dit, propose de vérifier, et peut continuer avec la suite.
- **GUI-11** Quitter ou fermer l'app ne perd rien : « Guide-moi » reprend à la même étape.
- **GUI-12** Quand toutes les étapes sont réussies, Tok propose de jouer le morceau d'une traite, à deux mains (spec 21).
- **GUI-13** Tout se fait sans quitter le clavier du piano : chaque action est aussi sur une touche.

## Indications

- L'ordre des étapes et la prochaine à faire sont une règle du domaine, calculée à partir du disque. Rien de plus n'est enregistré.
- `Disc` garde aujourd'hui une seule prise par passage, toutes mains confondues (PRO-02). C'est le vrai changement : le format de `progression/` passe à la version 3, avec une conversion (PRO-05).
- « L'usure » et « Trou de mémoire » (spec 17) partent de la prise gravée : à relire ensemble avant de coder l'une ou l'autre.
- Mot proposé pour le glossaire : « Guide-moi », `guided` dans le code ; « Étape », `Stage` étant pris, `PassageStep`.

## À décider par le propriétaire

- Le seuil : 80 % comme pour graver, ou 100 % avant de passer à la suite.

## Hors sujet

Ralentir ou accélérer tout seul, choisir un autre ordre des mains, et un programme sur plusieurs morceaux (spec 19).
