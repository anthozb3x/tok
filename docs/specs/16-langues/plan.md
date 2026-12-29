# Plan : langues

- Le texte anglais est écrit dans le code et sert de clé : `tr('Start')`. Le français est un catalogue, dans `app/assets/translations/fr.json` : des données, pas du code.
- `tok_design/translation.dart` est en Dart pur : les ViewModels et les composants s'en servent. Le domaine garde ses messages en anglais, l'écran les traduit.
- `trn` choisit entre singulier et pluriel selon la règle de la langue. Zéro est au singulier en français.
- Ajouter une langue : un fichier de plus, une valeur de `Language`, un cas dans `app_tok.dart` et `saved_names.dart`.

Écarté : `gen_l10n` de Flutter. Il ajoute deux dépendances, du code généré et un `BuildContext` là où nos écrans n'en ont pas.
