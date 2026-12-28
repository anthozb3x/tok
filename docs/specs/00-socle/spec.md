# 00. Socle

## But

Un dépôt qui se construit, se teste et se vérifie avec une seule commande, sur Windows et Linux.

## Exigences

- **SOC-01** Le dépôt est un espace de travail Dart (`workspace` dans le `pubspec.yaml` racine) avec `app` et les quatre paquets de `docs/architecture.md`.
- **SOC-02** `app` démarre sur Windows et affiche une fenêtre « Tok » de 1440 x 900, redimensionnable, avec un minimum de 1180 x 720.
- **SOC-03** `python outils/verifier.py` réussit : formatage, analyse sans aucun avertissement, tests, règles d'import et couverture des exigences.
- **SOC-04** Les règles d'import de l'architecture sont contrôlées. Un import interdit ajouté dans `tok_domaine` fait échouer la vérification.
- **SOC-05** Une CI GitHub Actions lance la vérification sur Linux et construit l'app sur `windows-latest`, à chaque push sur `construction` et `main`.
- **SOC-06** L'app Windows construite par la CI est disponible en artefact.
- **SOC-07** Les polices Bricolage Grotesque et Onest sont livrées dans l'app avec leur licence OFL. Rien n'est téléchargé au lancement.
- **SOC-08** La vérification refuse un bloc de code copié d'un fichier à l'autre, un fichier de plus de 300 lignes et un style écrit à la main dans un écran.

## Indications

- Vérifie les versions actuelles des paquets sur pub.dev avant de les fixer, et note-les dans `plan.md`.
- Sous Linux, l'analyse et les tests doivent passer sans Visual Studio.
- Écris les versions de Flutter et de Python dans un seul endroit, lu par la CI.

## Hors sujet

Tout écran réel. La fenêtre peut être vide.
