# Plan : socle

- Espace de travail Dart, `resolution: workspace` partout, un seul `pubspec.lock`.
- Versions fixées dans `versions.env`, lu par la CI : Flutter 3.50.4 (Dart 3.14.4), Python 3.13.
- Paquets, versions lues sur pub.dev le 28 décembre 2026 : `flutter_riverpod` 3.5.0, `flutter_lints` 6.0.0, `meta` et `test` alignés sur Flutter.
- Taille de fenêtre dans le code natif (`main.cpp`, `win32_window.cpp`), sans paquet de plus.
- Polices variables dans `tok_design/fonts`, avec leur licence OFL.
- Le vérificateur est testé sur une copie du dépôt où l'on glisse une faute.

Risque : aucune machine Windows ici. La CI ouvre l'app et contrôle le titre de la fenêtre.
