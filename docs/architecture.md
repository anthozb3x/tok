# Architecture

Tok est une app Flutter, organisée en **MVVM** et en **Domain-Driven Design**, avec un outil Python local qui prépare les morceaux.

**La règle** : rien de ce qui se passe entre une touche enfoncée et le son ou l'écran ne passe par Python.

## Les couches

```mermaid
flowchart TD
  V["Vue (widgets)"] --> VM["ViewModel"]
  VM --> A["Cas d'usage"]
  A --> D["Domaine"]
  I["Infrastructure"] --> D
  C["Composition (app)"] --> I
  C --> VM
```

| Couche | Rôle | Paquet | Peut importer |
| --- | --- | --- | --- |
| Domaine | Règles, entités, objets valeur, événements, interfaces des dépôts | `packages/tok_domain` | Rien, sauf `dart:core`, `dart:math`, `dart:async`, `dart:collection`, `package:meta` |
| Application | Cas d'usage, un par intention de l'utilisateur | `packages/tok_application` | Domaine |
| Infrastructure | MIDI, son, fichiers, lancement de Python | `packages/tok_infra` | Domaine, paquets techniques |
| Design | Tons, typo, composants, piano qui marche, peinture de la partition | `packages/tok_design` | Flutter. Ni domaine, ni infrastructure |
| Présentation | Vues et ViewModels | `app/lib/features/*` | Application, domaine, design |
| Composition | Relie les interfaces à leurs implémentations | `app/lib/composition/` | Tout |

`tools/verify.py` contrôle ces imports et refuse le code en double. Une violation fait échouer la vérification.

## MVVM

- **Vue** : un widget sans logique. Elle affiche un état et transmet des intentions.
- **ViewModel** : un `Notifier` Riverpod. Il expose un état immuable et des méthodes nommées par intention (`play()`, `turnPage()`). Il ne contient aucune règle de jeu et n'importe pas `package:flutter`.
- **État** : une classe immuable par écran. Les cas exclusifs sont une `sealed class`.

```
app/lib/features/piece/
├── piece_view.dart
├── piece_view_model.dart
└── piece_state.dart
```

Pour l'animation à chaque image (notes qui descendent), la Vue lit une horloge et des données immuables. L'état du ViewModel ne change que sur un événement : note juste, note fausse, passage fini.

## DDD : les contextes

| Contexte | Agrégat racine | Ce qu'il décide |
| --- | --- | --- |
| Partition | `Piece` | Mesures, notes, découpage en passages |
| Jeu | `Session` | Note attendue, note juste ou fausse, score, gravure |
| Progression | `Disc` | Prises gravées, meilleure prise, morceau fini |
| Contrôle | `Checkup` | Doutes, corrections, validation |
| Matériel | `KeyboardPlugged` | Étendue du clavier, branché ou non |
| Réglages | `Settings` | Préférences de l'utilisateur |

Les contextes se parlent par **événements du domaine** (`PassageEngraved`, `NoteMissed`, `KeyboardUnplugged`) ou par identifiants, jamais en modifiant l'agrégat d'un autre.

- **Objets valeur** : `Pitch`, `Beat`, `Tempo`, `Score`, `NoteId`, `Hand`. Ils refusent une valeur invalide à la construction.
- **Dépôts** (interfaces dans le domaine) : `PieceRepository`, `ProgressRepository`, `SettingsRepository`.
- **Ports** (interfaces dans le domaine) : `NoteSource`, `SoundOutput`, `Atelier`, `Clock`.
- **Erreurs** : les échecs prévus sont des types (`ImportFailure`), pas des exceptions qui remontent à l'écran.

## Glossaire

Le code et les tests parlent **anglais**, l'app et la documentation parlent français. Un mot a une seule traduction.

| Mot de l'app | Dans le code | Sens |
| --- | --- | --- |
| Morceau | `Piece` | Une partition importée |
| Partition | `sheet` | Ce qui se lit à l'écran |
| Passage | `Passage` | Quatre mesures, l'unité de travail |
| Pas | `NoteStep` | Les notes à jouer en même temps |
| Séance | `Session` | Une partie jouée sur un passage |
| Guide-moi | `Guide` | Main droite, main gauche, les deux, puis le passage suivant |
| Étape | `PassageStep` | Un passage à graver avec les mains données |
| D'une traite | `straight` | Du passage ouvert à la fin du morceau, sans arrêt |
| Écouter, apprendre, prise | `Mode.listen`, `learn`, `take` | Les trois façons de jouer |
| Apprendre | `learn` | Le morceau attend la bonne note |
| Prise | `Take` | Jouer le passage pour le graver |
| Graver | `engrave` | Réussir une prise, à 80 % ou plus |
| Sillon | `Groove` | La trace d'un passage gravé sur le disque |
| Disque | `Disc` | La progression d'un morceau |
| Pochette | `Sleeve` | L'image d'un morceau au répertoire |
| Doute | `Doubt` | Une mesure que l'import n'est pas sûr d'avoir bien lue |
| Contrôle | `Checkup`, `review` | Les doutes d'un morceau, et l'écran qui les traite |
| Étiquette | `KeyLabel` | Une action posée sur une touche |
| Atelier | `Atelier` | L'outil Python |

Les fichiers de l'utilisateur et le JSON de l'atelier gardent leurs clés d'origine, en français. `saved_names.dart` fait le lien : renommer du code ne doit jamais rendre un fichier illisible.

## Le dépôt

```
tok/
├── app/                     Flutter : vues, ViewModels, composition
├── packages/
│   ├── tok_domain/
│   ├── tok_application/
│   ├── tok_infra/
│   └── tok_design/
├── atelier/                 Python : import, contrôle, dessin
├── morceaux/                exemples du domaine public
├── tools/                   vérification
└── docs/                    specs, état, journal, design
```

## Le dossier d'un morceau

C'est le contrat entre Python et Flutter. Une fois le dossier prêt, l'app n'a plus besoin de Python.

```
mon-morceau/
├── source.musicxml      la partition, avec un id par note
├── morceau.json         version, titre, tempo, mesures, notes
├── ruban/01.svg …       chaque passage sur une ligne, pour le jeu
├── passages/01.svg …    chaque passage en page, pour le livre
└── controle.json        doutes et corrections
```

```json
{ "id": "n128", "midi": 67, "main": "droite", "mesure": 5, "debut": 16.0, "duree": 1.0 }
```

- Les temps sont en noires, pas en secondes.
- Le même `id` est dans `source.musicxml`, dans `morceau.json` et dans les dessins.
- Corriger une mesure ne change pas les `id` des autres notes.
- `version` permet de faire évoluer le format.

La progression est à part, dans `progression/<morceau>.json`.

## L'atelier Python

Ce n'est pas un serveur. Flutter lance une commande, lit l'avancement ligne par ligne en JSON, puis lit le dossier produit.

```
atelier importer partition.musicxml --vers <dossier>
atelier lire-photo page1.jpg page2.jpg --vers <dossier>
atelier redessiner <dossier>
```

## La partition à l'écran

Verovio produit du SVG. `tok_design` le convertit une fois en liste de dessin (chemins, transformations, `id` de la note), puis la peint avec un `CustomPainter`. Colorer une note, c'est changer l'encre des éléments qui portent son `id`. Aucun paquet SVG n'est nécessaire : Verovio 6.5 n'utilise que `g`, `path`, `use`, `polygon`, `ellipse`, `polyline`, `rect`, `text` et `tspan`.

## Le direct

- Le son part dès que la touche est enfoncée, sans attendre le jugement.
- L'horloge du son commande, l'écran suit.
- Objectif : moins de 20 ms entre la touche et le son. À mesurer avec un vrai clavier.

## Plus tard : la tablette

Seule l'implémentation du port `Atelier` change : `verovio_flutter` remplace Python. Les photos restent sur le PC.
