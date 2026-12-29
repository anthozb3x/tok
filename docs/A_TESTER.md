# À tester par un humain

Ce que personne ne peut vérifier automatiquement. Garder l'identifiant de l'exigence et dire comment tester.

| Exigence | Quoi tester | Comment | Résultat |
| --- | --- | --- | --- |
| SOC-02 | La fenêtre fait 1440 x 900, se redimensionne et refuse moins de 1180 x 720 | Ouvrir l’app Windows et tirer un coin de la fenêtre | |
| MAT-01, MAT-02 | Le clavier USB est trouvé, puis perdu et retrouvé sans relancer | Le brancher, le débrancher et le rebrancher pendant que l’app est ouverte | |
| MAT-07, MAT-08 | Le piano sonne bien, du plus doux au plus fort, et s’éteint sans clic | Jouer la même note de plus en plus fort, puis lâcher | |
| MAT-12 | Le retard entre la touche et le son, objectif moins de 20 ms | Filmer la touche et le haut-parleur au ralenti, ou écouter au casque | |
| REP-04 | Déposer un fichier depuis l’explorateur marche sur tous les écrans | Glisser un `.musicxml` dans la fenêtre, depuis le livre puis depuis les réglages | |
| INS-03 | L’installeur s’ouvre sur un PC normal. Windows prévient que l’éditeur est inconnu : c’est attendu, l’app n’est pas signée | Télécharger `tok-installeur` depuis la CI, choisir « Informations complémentaires », puis « Exécuter quand même » | |
| INS-05 | La désinstallation dit que les données restent | Désinstaller Tok depuis les paramètres de Windows et lire le message | |
