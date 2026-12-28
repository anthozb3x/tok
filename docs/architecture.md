# Architecture

Flutter gère tout ce qui se passe pendant que tu joues. Python prépare les morceaux, une seule fois, à l'import.

**La règle** : rien de ce qui se passe entre une touche enfoncée et le son ou l'écran ne passe par Python.

```mermaid
flowchart LR
  subgraph I["À l'import, une fois"]
    P["Photo"] --> H["homr"]
    H --> C["Contrôle des mesures"]
    X["MusicXML ou MIDI"] --> C
    C --> V["Verovio"]
  end
  V --> D["Dossier du morceau"]
  D --> M
  subgraph J["En direct, dans Flutter"]
    K["Clavier MIDI"] --> S["Son"]
    K --> M["Moteur de jeu"]
    M --> E["Écran"]
    M --> R["Prises et progression"]
  end
```

## Le dépôt prévu

```
tok/
├── app/                 Flutter : écrans, navigation, réglages
├── packages/
│   ├── tok_core/        Dart pur : morceau, passages, jeux, score
│   ├── tok_partition/   lit le dessin de Verovio et le peint
│   ├── tok_marque/      tons, typo, boutons, piano qui marche
│   └── tok_entrees/     clavier MIDI, son, clavier du PC
├── atelier/             Python : import, contrôle, dessin
└── morceaux/            exemples du domaine public
```

`tok_core` ne dépend ni de Flutter, ni du MIDI, ni de Python. On le teste en rejouant des parties enregistrées.

## Les paquets

| Besoin | Paquet | Où |
| --- | --- | --- |
| Clavier MIDI | `flutter_midi_command` | `tok_entrees` |
| Son | `flutter_soloud` | `tok_entrees` |
| État des écrans | `flutter_riverpod` | `app` |
| Dessin de la partition | `verovio` (Python) | `atelier` |
| Lecture de photo | `homr` (Python) | Module photo |
| Partition sur tablette | `verovio_flutter` | Plus tard |

## Les interfaces

Les noms pourront bouger pendant l'essai.

```dart
// tok_core
class Note { String id; int midi; Main main; int mesure; double debut, duree; }
class NoteJouee { int midi; int force; Duration heure; bool enfoncee; }

abstract class Moteur {
  void jouer(NoteJouee note);
  Stream<EtatJeu> get etats;
}

// tok_entrees
abstract class SourceNotes { Stream<NoteJouee> get notes; }
abstract class Piano { void enfoncer(int midi, int force); void relacher(int midi); }

// app : le seul endroit qui lance Python
abstract class Atelier { Stream<Avancement> importer(File source, Directory vers); }
```

## Le dossier d'un morceau

C'est le contrat entre Python et Flutter. Une fois le dossier prêt, l'app n'a plus besoin de Python.

```
mon-morceau/
├── source.musicxml      la partition, avec un identifiant par note
├── morceau.json         titre, tempo, mesures, liste des notes
├── ruban.svg            tout le morceau sur une ligne, pour le jeu
├── passages/01.svg …    les pages du livre
└── controle.json        mesures douteuses et corrections
```

```json
{ "id": "n128", "midi": 67, "main": "droite", "mesure": 5, "debut": 16.0, "duree": 1.0 }
```

- Les temps sont en noires, pas en secondes.
- Le même `id` se retrouve dans le dessin : c'est ce qui permet de colorer la bonne note.
- Corriger une mesure ne change pas les `id` des autres notes.
- La progression est rangée à part, dans `progression/`.

## L'atelier Python

Ce n'est pas un serveur. Flutter lance une commande, suit son avancement, puis lit le dossier produit.

```
atelier importer partition.musicxml --vers morceaux/mon-morceau
atelier lire-photo page1.jpg page2.jpg --vers morceaux/mon-morceau
atelier redessiner morceaux/mon-morceau
```

## Le contrôle des mesures

| Contrôle | Ce qui crée un doute |
| --- | --- |
| Rythme | La durée d'une main ne remplit pas la mesure |
| Altérations | Une note isolée hors de la tonalité |
| Zones cachées | Reflet, pli ou bord coupé sur la photo |

Un passage avec un doute reste jouable, mais ne peut pas être gravé. Une mauvaise note qui a la bonne durée et reste dans la tonalité n'est pas détectée : une relecture à l'écoute et un bouton « Cette note est fausse » servent de filets.

## Le son

[Salamander Grand Piano](https://sfzinstruments.github.io/pianos/salamander) d'Alexander Holm, un Yamaha C5, licence CC-BY 3.0. Une version allégée sera livrée avec l'app, la version complète sera en option.

## Ce qui reste à prouver

- [ ] Peindre la partition dans Flutter et colorer une note en direct
- [ ] Moins de 20 ms entre la touche et le son, avec un vrai clavier
- [ ] Livrer Python avec l'app sous Windows
- [ ] Le poids du module photo
