# Plan : répertoire et import

- `DepotMorceauxDossier` : un dossier par morceau dans `morceaux/`, nommé d'après le fichier. `origine.json` garde l'empreinte du fichier pour le reconnaître.
- `AjouterMorceau.remplacer` compare les `id` des notes avant et après : la progression ne reste que s'ils sont les mêmes.
- `fonctions/repertoire/` et `fonctions/import/` : deux ViewModels. L'import continue si on quitte l'écran, et le répertoire donne de ses nouvelles.
- `BacDeDisques` ne construit que les pochettes visibles.
- `file_selector` 1.1.0 (BSD-3), `desktop_drop` 0.8.4 (Apache-2.0, la 0.9 ne s'accorde pas avec `file_selector`), `url_launcher` 6.3.3 (BSD-3), `crypto` 3.0 (BSD-3).

Risque : l'atelier absent. L'échec est clair, et la spec 12 le livre avec l'app.
