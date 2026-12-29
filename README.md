<p align="center"><img src="docs/images/logo.svg" alt="Tok" width="420"></p>

# Tok

Une app de bureau open source pour apprendre le piano, morceau par morceau.

Tu branches ton clavier MIDI, tu choisis un morceau et tu joues. Tok te montre la vraie partition, suit ce que tu joues et découpe le morceau en passages courts à maîtriser.

> **État du projet : première version à essayer.** Tout ce qui suit marche dans les tests. L'app a encore besoin d'être jouée avec de vrais claviers : voir [ce qui reste à tester](docs/A_TESTER.md).

## Ce que fait Tok

- Jouer avec un clavier MIDI, ou avec le clavier du PC
- Importer un fichier MusicXML ou MIDI
- Lire une partition papier à partir d'une photo, avec un contrôle des mesures douteuses. Le module qui lit les photos n'est pas encore publié
- Un vrai son de piano à queue
- Fonctionner sans compte et sans serveur

<p align="center"><img src="docs/images/poses.svg" alt="Le piano de Tok dans ses différentes poses" width="720"></p>

Tok parle français et anglais.

## Les écrans

| Le livre | En jeu |
| --- | --- |
| ![Un morceau découpé en passages, avec sa partition](docs/images/app-livre.png) | ![Les notes descendent vers leur touche](docs/images/app-jeu.png) |
| **Le répertoire** | **Le premier lancement** |
| ![Les pochettes des morceaux](docs/images/app-repertoire.png) | ![Bienvenue](docs/images/app-bienvenue.png) |

## Installer

Il n'y a pas encore de version publiée. L'installeur Windows est fabriqué à chaque changement :

1. Ouvre la dernière exécution réussie dans [Actions](https://github.com/anthozb3x/tok/actions/workflows/ci.yml).
2. Télécharge `tok-installeur`, tout en bas de la page. Il faut un compte GitHub.
3. Lance l'installeur. Windows prévient que l'éditeur est inconnu, parce que l'app n'est pas signée : « Informations complémentaires », puis « Exécuter quand même ».

Tok s'installe pour toi seul, sans droits d'administrateur. Tes morceaux et tes prises restent sur ton PC, même si tu le désinstalles.

À partir de la version 0.2, Tok demande à GitHub au lancement s'il existe une nouvelle version, et l'installe si tu cliques. Rien d'autre n'est envoyé, et un réglage coupe cette vérification.

## Construire

Il faut [Flutter](https://docs.flutter.dev/get-started/install) et Python, dans les versions de [versions.env](versions.env). Sous Windows, il faut aussi Visual Studio avec « Développement Desktop en C++ ». Sous Linux, il faut `clang`, `cmake`, `ninja`, `libgtk-3-dev` et `libasound2-dev`.

```bash
pip install -r atelier/requirements-dev.txt
flutter pub get
cd app && flutter run
```

Tout vérifier, comme la CI :

```bash
python tools/verify.py
```

## Technique

- **Flutter** pour l'app, en MVVM et Domain-Driven Design
- **Python** en local pour préparer les morceaux à l'import, avec [Verovio](https://www.verovio.org)

Le projet suit une méthode « la spec d'abord » : chaque fonction est décrite dans [docs/specs](docs/specs) avant d'être codée.

- [L'architecture](docs/architecture.md)
- [Le design](docs/design)
- [L'avancement](docs/ETAT.md)

## Participer

Les idées et les retours sont les bienvenus dans les issues. Le plus utile aujourd'hui : faire le [parcours de quinze minutes](docs/A_TESTER.md#parcours-de-quinze-minutes) avec un vrai clavier.

Pour coder, lis [CLAUDE.md](CLAUDE.md) : les règles sont les mêmes pour les humains. Une exigence d'abord, un test qui porte son nom, puis le code. `python tools/verify.py` doit réussir.

Merci de ne pas envoyer de partition protégée par le droit d'auteur : les exemples du dépôt doivent être du domaine public.

## Licence

- **Le code** : [AGPL-3.0](LICENSE). Tu peux l'utiliser, le modifier et le diffuser. Si tu diffuses une version modifiée, ou si tu la proposes en ligne, tu partages aussi son code.
- **Le nom, le logo et le personnage** : ils ne sont pas couverts par cette licence. Voir [MARQUE.md](MARQUE.md).
- **Le son de piano** : Salamander Grand Piano, par Alexander Holm, CC-BY 3.0.

Copyright © 2026 Anthony Béal
