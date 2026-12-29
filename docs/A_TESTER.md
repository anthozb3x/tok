# À tester par un humain

Ce que personne ne peut vérifier automatiquement. Le parcours de quinze minutes est à la fin. Garder l'identifiant de l'exigence et dire comment tester.

| Exigence | Quoi tester | Comment | Résultat |
| --- | --- | --- | --- |
| SOC-02 | La fenêtre fait 1440 x 900, se redimensionne et refuse moins de 1180 x 720 | Ouvrir l’app Windows et tirer un coin de la fenêtre | |
| MAT-01, MAT-02 | Le clavier USB est trouvé, puis perdu et retrouvé sans relancer | Le brancher, le débrancher et le rebrancher pendant que l’app est ouverte | |
| MAT-07, MAT-08 | Le piano sonne bien, du plus doux au plus fort, et s’éteint sans clic | Jouer la même note de plus en plus fort, puis lâcher | |
| MAT-12 | Le retard entre la touche et le son, objectif moins de 20 ms | Filmer la touche et le haut-parleur au ralenti, ou écouter au casque | |
| REP-04 | Déposer un fichier depuis l’explorateur marche sur tous les écrans | Glisser un `.musicxml` dans la fenêtre, depuis le livre puis depuis les réglages | |
| INS-03 | L’installeur s’ouvre sur un PC normal. Windows prévient que l’éditeur est inconnu : c’est attendu, l’app n’est pas signée | Télécharger `tok-installeur` depuis la CI, choisir « Informations complémentaires », puis « Exécuter quand même » | |
| INS-05 | La désinstallation dit que les données restent | Désinstaller Tok depuis les paramètres de Windows et lire le message | |
| PHO-01 | **Décision à prendre : où héberger le module photo ?** Tant que `adresse` est vide dans `app/assets/module_photo.json`, l’app dit que le module n’est pas publié | Prendre l’archive `module-photo-windows` de la CI, la déposer (une release GitHub convient), puis recopier son `module_photo.json` avec l’adresse | |
| PHO-04, PHO-05 | Une vraie photo de partition se lit bien | Photographier une page au téléphone, bien éclairée, puis une floue et une sombre | |
| FIN-09 | Relire la demande de fusion vers `main`, puis décider | L’ouvrir sur GitHub. Elle n’est pas fusionnée | |
| MAJ-05 | Se mettre à jour depuis l’app installée | Publier deux versions, installer la première, l’ouvrir, puis « Mettre à jour ». Regarder si Windows affiche une alerte | |

## Parcours de quinze minutes

Avec un vrai clavier MIDI branché en USB et l'installeur de la CI (`tok-installeur`). Note ce qui surprend, même un détail.

1. **Installer (2 min).** Lance l'installeur. Windows prévient que l'éditeur est inconnu : c'est attendu. Tok s'ouvre sur « Apprends un vrai morceau. »
2. **Brancher et régler (2 min).** Branche le clavier pendant que l'écran le demande. Joue la touche la plus grave, puis la plus aiguë. Le clavier dessiné a le bon nombre de touches.
3. **Le son (2 min).** Joue doucement, puis fort, puis avec la pédale. Le piano suit la force, et les notes s'éteignent sans clic. Le son vient-il au moment où le doigt touche le fond ?
4. **Apprendre (3 min).** Ouvre l'Ode à la joie en jouant la touche sous « Ouvrir ». Écoute le passage 1, puis « À toi de jouer ». Fais une faute exprès : la touche se raye et Tok dit quoi chercher.
5. **Débrancher (1 min).** Tire le câble en plein jeu. « Ton clavier est parti. » s'affiche. Rebranche et reprends.
6. **Une prise (3 min).** Fais une prise du passage 1. Ratée, regarde si la mesure indiquée est la bonne. Gravée, le sillon se trace et l'écran passe en encre.
7. **Un fichier à toi (1 min).** Glisse un `.musicxml` ou un `.mid` dans la fenêtre, puis joue-le.
8. **Fermer et rouvrir (1 min).** La prise est toujours là, dans Progrès et sur le disque.

