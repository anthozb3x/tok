# Journal

Le plus récent en bas. Une entrée par session : ce qui est fait, ce qui a surpris, la prochaine action.

## 2026-12-28

- **00 Socle, fait.** Espace de travail, polices, CI, vérificateur testé avec des fautes glissées dans une copie. L'ouverture de la fenêtre sous Windows est prouvée par la CI, pas ici.
- **01 Design, fait.** Tous les widgets du tableau, comparés à l'œil aux maquettes 01, 04, 06 et 10, puis figés en images. Surprise : sans `Navigator`, rien n'a le focus au départ, donc `EcranTok` ouvre son `FocusScope`.
- **02 Partition, fait.** MusicXML, MXL et MIDI donnent un `Morceau`. Le lecteur MIDI est maison.
- **03 Atelier, fait.** Import de l’Ode en 0,2 s, dessins identiques d’une fois à l’autre grâce à `xmlIdSeed`.
- **04 Peinture, fait.** Même dessin que CairoSVG, à l’œil. Un ruban de 20 notes se peint en 2,6 ms ici, image comprise.
- **06 Moteur de jeu, fait** avant la 05, qui n’en dépend pas : c’est du Dart pur, sans matériel.
- **05 Matériel et son, fait** côté code. Banque Salamander : 120 sons, 12,9 Mo. Le vrai moteur audio a chargé la banque et joué 32 notes ici, sur une sortie audio fictive. Aucun vrai clavier ni haut-parleur n’a servi.
  Surprise : ce test sur le vrai moteur a trouvé un réglage du journal qui levait une erreur, avalée en « sans carte son ». L’app aurait été muette. Les pannes du son laissent maintenant leur cause dans le journal.
- **07 Écrans de jeu, fait.** L’Ode à la joie se joue du livre à « Tout est gravé » dans un test. L’app construite pour Linux a été lancée ici pour de vrai : elle s’ouvre, installe l’Ode et charge le son.
- **08 Répertoire et import, fait.** Surprise : attendre la fin d’un abonnement (`cancel`) bloque dans les tests de widgets.
- **09 Progression et 10 Réglages, faits.** Premier lancement, réglages, progrès et licences.
- **11 Contrôle et correction, fait.** Les doutes et les corrections passent par l’atelier. Le brouillon de l’app et le résultat de l’atelier sont comparés dans un test.
  Surprise : `.gitignore` cachait tout dossier `progression/`, donc aussi celui du domaine. Les tests passaient ici et la CI échouait depuis la 07. Toujours regarder la CI après un push.
- **12 Installation Windows, fait.** La CI construit un installeur de **34 Mo** (83 Mo une fois installé), l’installe, ouvre l’app, importe l’Ode sans Python, met à jour et désinstalle. Tout a réussi le 29 décembre 2026.
- **13 Lecture de photo, fait** côté code. Le vrai module relit deux pages propres de l’Ode avec au moins 95 % des hauteurs. Reste une décision humaine : où l’héberger.
- **14 Finitions.** 40 écrans et états ouverts à trois tailles et avec un texte à 130 %. Les premiers contrôles passaient tous : les regarder à l'œil a montré un texte sous le disque, un bouton sur la partition et un mot coupé en deux. Les contrôles les voient maintenant. Sous Linux, l'app de release s'ouvre en 0,2 s et prend 361 Mo avec l'Ode ouverte.
- **14 Finitions, fait.** Sous Windows, l'app installée démarre en 0,7 s et prend 159 Mo avec l'Ode ouverte. Le module photo y pèse 286 Mo. Demande de fusion ouverte, non fusionnée : https://github.com/anthozb3x/tok/pull/1
- **Prochaine action : humaine.** Faire le parcours de quinze minutes de `docs/A_TESTER.md` avec un vrai clavier, et choisir où héberger le module photo.

## Premier essai avec un vrai clavier

- Le clavier marche. Retour : la prise doit attendre, et un décalage. Cause trouvée : une note était à jouer 98 px au-dessus des touches, environ une seconde avant de les atteindre à 70 %. Elle touche maintenant le clavier à son heure, et un test le mesure.
- **Prochaine action** : réessayer. S'il reste un décalage, essayer « Mesurer » dans les réglages du clavier.
- **15 Mise à jour.** Tok cherche une nouvelle version, l'annonce au répertoire et l'installe en un clic. Le téléchargement vérifié est partagé avec le module photo. Aucune version n'est encore publiée : c'est un geste humain.
- **15 Mise à jour, fait.** Dans la CI Windows, l'installeur lancé avec les options de Tok met l'app à jour, la rouvre et garde les réglages. Le trajet complet depuis une vraie release reste à essayer.
- **Code en anglais.** 212 fichiers renommés par dictionnaire. Preuve que rien n'a bougé : les images de référence sont identiques, sauf deux qui affichent le nom d'une valeur.
- **16 Langues, fait.** L'app parle français et anglais, selon le système ou un réglage. Les écrans français sont restés identiques à l'image près, sauf « À propos ». Les contrôles de mise en page passent aussi en anglais.

## Audit du code

- **Trois bugs corrigés**, chacun avec son test : une mesure signalée pendant une prise n'empêchait pas de graver (CTL-05), des notes restaient en français dans l'app anglaise (LAN-05), et annuler une correction gardait la prise jouée sur les notes corrigées (CTL-09).
- **Rangement.** Renommer un morceau, graver et nommer une main ne s'écrivent plus qu'une fois. Les réglages passent par leurs ViewModels. `GameRun` sort la séance en cours de `PieceViewModel`. `Score.engraves` remplace `Score.low`, un nom mal traduit.
- **Lecteurs MusicXML et MIDI en Dart gardés.** Ils ne servent qu'aux tests, comme contrôle de l'atelier Python qui lit les fichiers pour l'app. Voir `docs/DECISIONS.md`.
- **Version 1.0.0**, demandée par le propriétaire : `develop` est fusionnée dans `main`, puis la CI publie l’installeur. Le module photo n’est pas encore hébergé, et le parcours de `docs/A_TESTER.md` reste à faire.

## Des jeux

- **17 Jeux, spec écrite.** Trou de mémoire, L'échauffement et L'usure, après une comparaison avec d'autres apps de piano. Aucun code.
- **Maquettes 27 à 34.** Un écran de plus que prévu : l'usure se voit dans le livre et dans Progrès. Les 26 anciennes sont identiques au pixel près.
- **Prochaine action** : le propriétaire relit la spec et les maquettes. Ensuite, `plan.md`, en commençant par Trou de mémoire.
- **18 Éclats et pluie, 19 Chemin, 20 Missions et flamme : specs et maquettes 35 à 45.** Aucun code. Le programme du chemin a vingt niveaux et demande la relecture d'un professeur de piano.
- **Prochaine action** : le propriétaire relit les quatre specs et choisit par laquelle commencer.

## Essai de la version 1.0.0

- Le propriétaire a essayé la 1.0.0 avec son vrai clavier : elle fonctionne bien. Le détail, point par point, de `docs/A_TESTER.md` n’a pas été relevé.

## D'une traite

- **21 D'une traite, spec écrite.** Écouter, apprendre et prendre tout le morceau sans s'arrêter entre les passages, comme demandé par le propriétaire. Aucun code ni maquette.
- **Prochaine action** : le propriétaire relit la spec, surtout le nom et la prise qui grave chaque passage en passant (TRA-08), puis dit si elle passe avant les specs 17 à 20.
- **21 D'une traite, lot 1 fait.** L'écoute va du passage ouvert à la fin du morceau, depuis le livre ou « C'est prêt. ». Une seule séance : une note tenue ne se coupe plus entre deux passages, y compris dans « Réécouter mes prises ».
- **22 Guide-moi, spec écrite.** Main droite, main gauche, puis les deux, passage après passage, sans cliquer. Aucun code.
- **22 Guide-moi, codé** avec un seuil à 80 %. Le disque garde une prise par main, et les fichiers de progression passent en version 3 : une version plus ancienne de Tok ne les relira pas.
- **Prochaine action** : lot 2 de la spec 21, Apprendre et Prise d'une traite. Il permet aussi de finir la 22 (GUI-12).
- **Version 1.1.0**, demandée par le propriétaire : l’écoute d’une traite et « Guide-moi », à essayer avec un vrai clavier.
