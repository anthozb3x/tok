# 03. Atelier

## But

L'outil Python qui transforme un fichier en dossier de morceau prêt à jouer.

## Exigences

- **ATE-01** `atelier importer <fichier> --vers <dossier>` crée le dossier décrit dans `docs/architecture.md` pour un `.musicxml` ou un `.mxl`.
- **ATE-02** Chaque note de `source.musicxml` a un `id` unique. Ceux qui existent déjà sont gardés.
- **ATE-03** Chaque passage est dessiné deux fois par Verovio : sur une ligne (`ruban/`) et en page (`passages/`).
- **ATE-04** Pour l'Ode à la joie, les 81 `id` de `morceau.json` sont dans les dessins, et aucun dessin ne contient un `id` inconnu.
- **ATE-05** `morceau.json` contient une `version` et respecte un schéma JSON écrit dans `atelier/`, contrôlé par un test Python et par un test Dart.
- **ATE-06** L'avancement sort en JSON, une ligne par étape : `{"etape": "dessin", "fait": 3, "total": 8}`. Les erreurs aussi, avec un code et un message en français.
- **ATE-07** Un échec ne laisse jamais un dossier à moitié écrit et ne touche pas à un dossier existant.
- **ATE-08** `atelier redessiner <dossier>` refait les dessins à partir de `source.musicxml`, sans changer les `id`.
- **ATE-09** Un `.mid` donne un dossier jouable sans dessin. L'app sait l'afficher.
- **ATE-10** L'import de l'Ode à la joie prend moins de 5 secondes.
- **ATE-11** Côté Flutter, `AtelierProcessus` (dans `tok_infra`) lance l'outil, transmet l'avancement, peut l'annuler et transforme chaque erreur en `EchecImport`.

## Indications

- Verovio 6.5 pour Python a déjà été testé : il garde les `id` du MusicXML dans le SVG et dans `renderToTimemap`.
- Réglages qui marchent : ruban avec `breaks: none` et `adjustPageWidth`, page avec `breaks: auto` et `pageWidth: 1050`. `breaks: line` avec une sélection de mesures donne des pages vides.
- `select({'measureRange': '5-8'})` se place avant `loadData`.
- `morceau.json` et la lecture Dart (spec 02) doivent dire la même chose : un test compare les deux sur l'Ode à la joie.
