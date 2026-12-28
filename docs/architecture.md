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
| Domaine | Règles, entités, objets valeur, événements, interfaces des dépôts | `packages/tok_domaine` | Rien, sauf `dart:core`, `dart:math`, `dart:async`, `dart:collection`, `package:meta` |
| Application | Cas d'usage, un par intention de l'utilisateur | `packages/tok_application` | Domaine |
| Infrastructure | MIDI, son, fichiers, lancement de Python | `packages/tok_infra` | Domaine, paquets techniques |
| Design | Tons, typo, composants, piano qui marche, peinture de la partition | `packages/tok_design` | Flutter. Ni domaine, ni infrastructure |
| Présentation | Vues et ViewModels | `app/lib/fonctions/*` | Application, domaine, design |
| Composition | Relie les interfaces à leurs implémentations | `app/lib/composition/` | Tout |

`outils/verifier.py` contrôle ces imports et refuse le code en double. Une violation fait échouer la vérification.

## MVVM

- **Vue** : un widget sans logique. Elle affiche un état et transmet des intentions.
- **ViewModel** : un `Notifier` Riverpod. Il expose un état immuable et des méthodes nommées par intention (`jouer()`, `tournerPage()`). Il ne contient aucune règle de jeu et n'importe pas `package:flutter`.
- **État** : une classe immuable par écran. Les cas exclusifs sont une `sealed class`.

```
app/lib/fonctions/livre/
├── livre_vue.dart
├── livre_view_model.dart
└── livre_etat.dart
```

Pour l'animation à chaque image (notes qui descendent), la Vue lit une horloge et des données immuables. L'état du ViewModel ne change que sur un événement : note juste, note fausse, passage fini.

## DDD : les contextes

| Contexte | Agrégat racine | Ce qu'il décide |
| --- | --- | --- |
| Partition | `Morceau` | Mesures, notes, découpage en passages |
| Jeu | `Seance` | Note attendue, note juste ou fausse, score, gravure |
| Progression | `Disque` | Prises gravées, meilleure prise, morceau fini |
| Contrôle | `Relecture` | Doutes, corrections, validation |
| Matériel | `ClavierBranche` | Étendue du clavier, branché ou non |
| Réglages | `Reglages` | Préférences de l'utilisateur |

Les contextes se parlent par **événements du domaine** (`PassageGrave`, `NoteRatee`, `ClavierDebranche`) ou par identifiants, jamais en modifiant l'agrégat d'un autre.

- **Objets valeur** : `Hauteur`, `Beat`, `Tempo`, `Score`, `IdNote`, `Main`. Ils refusent une valeur invalide à la construction.
- **Dépôts** (interfaces dans le domaine) : `DepotMorceaux`, `DepotProgression`, `DepotReglages`.
- **Ports** (interfaces dans le domaine) : `SourceNotes`, `SortieSon`, `Atelier`, `Horloge`.
- **Erreurs** : les échecs prévus sont des types (`EchecImport`), pas des exceptions qui remontent à l'écran.

## Glossaire

Ces mots sont ceux du code, des tests et de l'app.

| Mot | Sens |
| --- | --- |
| Morceau | Une partition importée |
| Passage | Quatre mesures, l'unité de travail |
| Pas | Les notes à jouer en même temps |
| Apprendre | Le morceau attend la bonne note |
| Prise | Jouer le passage au tempo |
| Graver | Réussir une prise, à 80 % ou plus |
| Sillon | La trace d'un passage gravé sur le disque |
| Disque | La progression d'un morceau |
| Doute | Une mesure que l'import n'est pas sûr d'avoir bien lue |
| Atelier | L'outil Python |

## Le dépôt

```
tok/
├── app/                     Flutter : vues, ViewModels, composition
├── packages/
│   ├── tok_domaine/
│   ├── tok_application/
│   ├── tok_infra/
│   └── tok_design/
├── atelier/                 Python : import, contrôle, dessin
├── morceaux/                exemples du domaine public
├── outils/                  vérification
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
