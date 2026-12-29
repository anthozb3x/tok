# Plan : atelier

- `atelier/atelier/` : `musicxml` et `midi` lisent, `partition` applique les règles, `dessins` appelle Verovio, `dossier` écrit tout ou rien, `commande` parle en JSON.
- Le dossier se prépare dans `.<nom>.chantier`, à côté, puis prend sa place par renommage.
- Mêmes règles qu'en Dart, contrôlées par un test qui compare les deux lectures de l'Ode à la joie.
- Codes d'erreur : les noms de `RaisonEchec`. L'app affiche ses propres phrases.
- Versions, lues sur PyPI le 28 décembre 2026 : Verovio 6.5.0, pytest 9.1.1, jsonschema 4.26.0, CairoSVG 2.9.1.
- L'Ode à la joie préparée est livrée dans `app/assets/morceaux/`. Un test vérifie qu'elle est à jour.

Risque : arrêter un processus sous Windows ne lance pas son ménage. L'app efface donc le chantier elle-même.
