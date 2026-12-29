# Décisions

Un choix pris sans pouvoir demander. Format : date, choix, raison, comment revenir en arrière.

- **2026-12-28, branche.** Cette session ne peut pousser que sur `claude/fervent-euler-gjb7hr`, pas sur `construction`. La CI écoute aussi `claude/**`. Retour en arrière : fusionner cette branche dans `construction`, puis retirer le motif de `ci.yml`.
- **2026-12-28, fenêtre.** Taille et minimum sont dans le code natif, sans `window_manager`. Retour en arrière : ajouter le paquet et retirer `WM_GETMINMAXINFO`.
- **2026-12-28, touche noire à jouer.** Elle est déjà pleine, donc un point clair la signale. Retour en arrière : `touche_dessinee.dart`.
- **2026-12-28, tons du disque.** Les maquettes utilisent deux gris hors palette pour les sillons. L'app prend `portee` et `sillon`, qui sont dans la palette.
- **2026-12-28, reprises.** Un morceau se joue comme il est écrit, une seule fois : les barres de reprise ne sont pas dépliées. Sinon un même passage aurait deux places. À revoir avec des utilisateurs.
- **2026-12-28, petites notes.** Elles durent un huitième de noire et se placent juste avant leur note, même si elles tombent dans la mesure d'avant.
- **2026-12-29, page du livre.** `pageWidth` vaut 900 au lieu des 1050 conseillés, et le nom « Piano » n'est pas dessiné : les quatre mesures font alors deux lignes de deux, comme la maquette. Retour en arrière : `atelier/dessins.py`.
- **2026-12-29, notes jouées pendant le décompte.** Plus de 240 ms avant la première note, elles ne comptent pas : on peut se chauffer les doigts.
- **2026-12-29, note répétée dans un accord.** En mode Apprendre, rejouer une note déjà juste d'un accord incomplet n'est pas une erreur.
- **2026-12-29, Bluetooth.** Tok n'écoute que les claviers USB. Le Bluetooth demande un paquet de plus et ne peut pas être essayé ici. Retour en arrière : ajouter `flutter_midi_command_ble` et ouvrir le transport dans `prise_midi_usb.dart`.
- **2026-12-29, clavier du PC.** Les deux premières touches du bas (W et X en français) changent d'octave.
- **2026-12-29, fin d'un « apprendre ».** Aucune maquette ne la montre. Elle reprend la forme de « Presque. » avec « Ça rentre. », le score et « Faire une prise ».
- **2026-12-29, « Réécouter mes prises ».** Le disque garde la force des notes, pas l'enregistrement : Tok rejoue tout le morceau avec cette force.
- **2026-12-29, titres au masculin.** « Joue-la à quelqu'un » devient « Joue ce morceau à quelqu'un », pour marcher avec n'importe quel titre.
- **2026-12-29, renommer et supprimer.** Les maquettes ne les montrent pas : deux boutons sous le titre du morceau, et un écran pour confirmer.
- **2026-12-29, morceau déjà ajouté.** Même nom de fichier ou même contenu : Tok propose de remplacer, de garder les deux ou d'annuler.
- **2026-12-29, réglages retirés des maquettes.** Pas d'interrupteur Bluetooth (voir plus haut) ni de « version complète » du piano : la télécharger demanderait un appel réseau qu'aucune spec ne prévoit.
- **2026-12-29, semaine.** « Cette semaine » montre les sept derniers jours et finit par aujourd'hui, comme le dit PRO-07, au lieu d'aller du lundi au dimanche.
- **2026-12-29, retard.** « Mesurer » donne le temps passé dans Tok, tampon audio compris. Le retard de la carte son ne se mesure pas sans micro.
- **2026-12-29, voix en plus.** Une deuxième voix qui s'arrête avant la fin de la mesure ne crée pas de doute : beaucoup de logiciels n'écrivent pas les silences. Elle en crée un si elle déborde.
- **2026-12-29, dessin de l'éditeur.** La mesure qu'on corrige est un dessin simplifié, qui réagit tout de suite. Verovio redessine quand on valide.
- **2026-12-29, éditeur.** Trois boutons de plus que la maquette : pointer, ajouter et supprimer une note, demandés par CTL-07.
- **2026-12-29, photo.** Le titre deviné par `homr` est ignoré : sur l'Ode, il lisait le tempo. Le morceau s'appelle « Sans titre » et « C'est prêt. » laisse l'écrire.
- **2026-12-29, module photo.** La fiche du module est livrée avec l'app, pour annoncer sa taille sans appel réseau.
- **2026-12-29, la prise attend.** Demandé par le propriétaire après son premier essai : se caler sur le tempo était trop dur. La spec 06 reçoit JEU-20 et la 07 ECR-15, à sa demande. Le tempo reste possible avec le réglage « Prise au tempo ».
- **2026-12-29, mise à jour automatique.** Demandée par le propriétaire : la spec 15 est ajoutée, FIN-05 autorise cet appel réseau et la 12 y renvoie. Tok demande la dernière version au lancement, mais ne télécharge rien sans un clic. Pour revenir en arrière : éteindre le réglage par défaut dans `Reglages`.
- **2026-12-29, publication à la main.** Le job `publier` ne part que si un humain le lance sur `main`. Changer `version` dans `app/pubspec.yaml` et `app/lib/version.dart` avant.
- **2026-12-29, code en anglais.** Demandé par le propriétaire, pour ouvrir le projet à plus de contributeurs. Identifiants, fichiers, commentaires et tests sont renommés. Les textes, la documentation et les commits restent en français. `outils/verifier.py` devient `tools/verify.py` : seuls ses noms et ses chemins ont changé, pas ses règles.
- **2026-12-29, fichiers inchangés.** Les morceaux, prises et réglages déjà enregistrés gardent leurs clés françaises. `saved_names.dart` relie les deux, avec un test.
- **2026-12-29, deux langues.** Demandées par le propriétaire : spec 16. L'anglais est le texte source, le français un catalogue. Un système ni français ni anglais reçoit l'anglais.
- **2026-12-29, branches.** Demandé par le propriétaire : le travail se fait sur `develop`, et `main` ne reçoit que des fusions. `develop` remplace `construction`, que les specs 00 et 14 citent encore. La CI écoute `develop` et n’écoute plus `claude/**`. Retour en arrière : `CLAUDE.md` et les deux fichiers de `.github/workflows`.
- **2026-12-29, règle en plus au vérificateur.** `tools/verify.py` refuse aussi qu’une Vue importe `features/services.dart` : les réglages appelaient le son, les morceaux et l’ouverture de fichiers sans ViewModel. La règle est plus stricte, aucune n’est assouplie.
- **2026-12-29, deux lecteurs de partitions.** Décidé par le propriétaire : les lecteurs MusicXML et MIDI en Dart restent, alors que l’app lit les fichiers avec l’atelier Python. Ils servent de contrôle : un test compare les deux lectures de l’Ode à la joie. Une règle de lecture se change donc des deux côtés. Retour en arrière : supprimer `tok_infra/lib/src/reading` et `assembly.dart`, puis porter les tests de la spec 02 sur Python.
- **2026-12-29, version 1.0.0.** Demandée par le propriétaire. L’image de référence d’« À propos » montre le numéro de version : à chaque nouvelle version, la reprendre dans l’artefact `images-differentes` de la CI, après l’avoir regardée.
- **2026-12-29, trois jeux.** Demandés par le propriétaire : spec 17, écrite sans code. Les jeux partent du morceau ouvert, sans points ni séries de jours. L'échauffement attend la bonne note et mesure le tempo du joueur, parce que se caler sur le tempo était trop dur au premier essai. Les paliers de l'usure (3, 7, 14, 30, 60 jours) et ceux de l'échauffement sont des choix de départ. Retour en arrière : retirer la spec 17 et sa ligne dans `docs/ETAT.md`.
- **2026-12-29, chemin, missions et flamme.** Demandés par le propriétaire, qui veut apprendre la théorie et en faire un peu chaque jour : specs 18, 19 et 20, écrites sans code. Elles ajoutent les séries de jours et les niveaux que la 09 laissait hors sujet. Un jour manqué laisse une braise, deux jours éteignent la flamme, et la plus longue reste. Les rangs comptent des choses apprises, pas des points. Retour en arrière : retirer ces trois specs et leurs lignes dans `docs/ETAT.md`.
