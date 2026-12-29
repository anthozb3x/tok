# 21. D'une traite

## But

Écouter ou jouer tout le morceau d'un coup, sans s'arrêter entre les passages ni tourner les pages. Demandé par le propriétaire le 2026-12-29, après son premier import de photos.

Le passage reste l'unité de travail : on apprend passage par passage, puis on joue d'une traite.

## Référence

Aucune maquette pour l'instant. Le choix s'ajoute au livre (écran 04) et à « C'est prêt. ». Le jeu reprend les écrans 05 et 06.

## Exigences

- **TRA-01** Le livre permet de choisir « Ce passage » ou « D'une traite ». Le choix vaut pour Écouter, Apprendre et Prise, et reste tant que le morceau est ouvert.
- **TRA-02** D'une traite, la musique part du passage ouvert dans le livre et va jusqu'à la dernière mesure. Depuis le premier passage, c'est donc tout le morceau.
- **TRA-03** Entre deux passages, rien ne coupe : ni écran, ni décompte, ni silence, ni action à faire. Une note ou une pédale tenue sur la limite continue de sonner.
- **TRA-04** La partition et le numéro du passage suivent la musique. La suite est visible avant d'arriver au bout de ce qui est affiché.
- **TRA-05** Les notes qui descendent ne s'arrêtent pas à la limite d'un passage. Le clavier zoome une seule fois, sur toutes les notes à jouer, et ne bouge plus.
- **TRA-06** **Écouter** : tout est joué au tempo choisi, avec les mains suivies comme aujourd'hui.
- **TRA-07** **Apprendre** : le morceau attend la bonne note, du début à la fin. JEU-04 à JEU-07 et JEU-11 s'appliquent.
- **TRA-08** **Prise** : chaque passage est noté séparément, avec les règles d'une prise normale. Il est gravé en passant s'il atteint 80 %, et sauvegardé aussitôt. Un passage raté n'arrête pas la musique.
- **TRA-09** Un passage qui contient un doute se joue d'une traite, mais n'est pas gravé (CTL-05). Un passage où la main choisie n'a rien à jouer est traversé sans être noté.
- **TRA-10** À la fin d'Apprendre ou de Prise, un seul bilan montre le score de chaque passage joué, ceux qui viennent d'être gravés et celui qui a le plus coincé. Il propose de travailler ce passage ou de tout reprendre.
- **TRA-11** La pause garde la position. En prise au tempo, la reprise repart du début du passage en cours, après un décompte. Les passages déjà notés restent notés.
- **TRA-12** Quitter en route garde ce qui est déjà gravé. Le livre s'ouvre au passage où l'on s'est arrêté.
- **TRA-13** Après un import, « C'est prêt. » propose « Tout écouter ». S'il y a des doutes, les vérifier reste l'action principale.
- **TRA-14** Un morceau venu d'un MIDI, sans partition, marche de la même façon dans les trois modes.
- **TRA-15** Un morceau de 200 mesures reste fluide : préparer une image prend moins de 8 ms en moyenne sur la machine de test.

## Indications

- « Réécouter mes prises » enchaîne déjà les passages, en ouvrant une séance pour chacun. Cela coupe les notes tenues : c'est à remplacer par une séance sur plusieurs passages, et « Réécouter mes prises » s'en sert aussi.
- `Session` porte sur un `Passage`. L'étendre à une suite de passages, sans second moteur.
- Les rubans sont dessinés par passage. Les mettre bout à bout à l'écran évite de changer l'atelier et les morceaux déjà importés.
- Deux lots, chacun utilisable seul : Écouter et « Tout écouter » d'abord, puis Apprendre et Prise.
- Mot proposé pour le glossaire : « D'une traite », `straightThrough` dans le code, « Straight through » dans l'app en anglais.

## Hors sujet

Choisir une fin avant la dernière mesure, jouer en boucle, déplier les reprises, et une note unique pour tout le morceau.
