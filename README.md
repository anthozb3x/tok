<p align="center"><img src="docs/images/logo.svg" alt="Tok" width="420"></p>

# Tok

Une app de bureau open source pour apprendre le piano, morceau par morceau.

Tu branches ton clavier MIDI, tu choisis un morceau et tu joues. Tok te montre la vraie partition, suit ce que tu joues et découpe le morceau en passages courts à maîtriser.

> **État du projet : tout début.** L'architecture et le design sont posés. Il n'y a pas encore d'app à installer.

## Ce qui est prévu

- Jouer avec un clavier MIDI, ou avec le clavier du PC
- Importer un fichier MusicXML ou MIDI
- Lire une partition papier à partir d'une photo, avec un contrôle des mesures douteuses
- Un vrai son de piano à queue
- Fonctionner sans compte et sans serveur

<p align="center"><img src="docs/images/poses.svg" alt="Le piano de Tok dans ses différentes poses" width="720"></p>

## Les écrans

Ce sont des maquettes, pas encore l'app.

| Le livre | En jeu |
| --- | --- |
| ![Un morceau découpé en passages](docs/images/ecran-livre.png) | ![Les notes à jouer au-dessus du clavier](docs/images/ecran-jeu.png) |
| **Vérifier une mesure** | **Les progrès** |
| ![Comparaison entre la photo et la lecture](docs/images/ecran-verifier.png) | ![Temps joué et morceaux](docs/images/ecran-progres.png) |

## Technique

- **Flutter** pour l'app, en MVVM et Domain-Driven Design
- **Python** en local pour préparer les morceaux à l'import, avec [Verovio](https://www.verovio.org)

Le projet suit une méthode « la spec d'abord » : chaque fonction est décrite dans [docs/specs](docs/specs) avant d'être codée.

- [L'architecture](docs/architecture.md)
- [Le design](docs/design)
- [L'avancement](docs/ETAT.md)

## Feuille de route

- [ ] L'essai : une partition affichée dans Flutter, une note se colore quand on la joue
- [ ] Le moteur de jeu et ses tests
- [ ] L'import MusicXML et MIDI
- [ ] Les écrans
- [ ] Le son du piano
- [ ] La lecture de photo

## Participer

Les idées et les retours sont les bienvenus dans les issues.

Merci de ne pas envoyer de partition protégée par le droit d'auteur : les exemples du dépôt doivent être du domaine public.

## Licence

- **Le code** : [AGPL-3.0](LICENSE). Tu peux l'utiliser, le modifier et le diffuser. Si tu diffuses une version modifiée, ou si tu la proposes en ligne, tu partages aussi son code.
- **Le nom, le logo et le personnage** : ils ne sont pas couverts par cette licence. Voir [MARQUE.md](MARQUE.md).
- **Le son de piano prévu** : Salamander Grand Piano, par Alexander Holm, CC-BY 3.0.

Copyright © 2026 Anthony Béal
