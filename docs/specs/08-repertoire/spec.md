# 08. Répertoire et import

## But

Choisir un morceau et ajouter les siens.

## Référence

Écrans `12` à `14`, `17`, `20`.

Chaque écran existe en code (`docs/design/html/`) et en image (`docs/design/ecrans/`).

## Exigences

- **REP-01** Le répertoire montre les morceaux en pochettes, avec leur titre, leur compositeur et leur progression. Le disque dépasse de la pochette choisie.
- **REP-02** Au premier lancement, l'Ode à la joie est déjà là.
- **REP-03** Un répertoire vide affiche « Silence radio. » et propose d'ajouter un morceau ou d'essayer l'Ode à la joie.
- **REP-04** On ajoute un `.musicxml`, un `.mxl` ou un `.mid` avec un sélecteur de fichier ou en le déposant n'importe où dans la fenêtre.
- **REP-05** Pendant l'import, l'avancement réel s'affiche. On peut annuler ou continuer en fond.
- **REP-06** À la fin, « C'est prêt. » montre le titre et le compositeur, modifiables, et le nombre de mesures, de passages et de mains.
- **REP-07** Un import raté explique la raison en une phrase et n'ajoute rien au répertoire.
- **REP-08** Importer deux fois le même fichier propose de remplacer. La progression est gardée si les `id` des notes n'ont pas changé.
- **REP-09** On peut renommer et supprimer un morceau. La suppression demande une confirmation.
- **REP-10** La pochette d'un morceau est toujours la même, choisie parmi les formes de `formes.json`.
- **REP-11** Les morceaux sont dans un dossier du profil de l'utilisateur, que l'app peut ouvrir.
- **REP-12** Le répertoire reste fluide avec 200 morceaux.
