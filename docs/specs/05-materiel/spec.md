# 05. Matériel et son

## But

Recevoir les notes d'un vrai clavier et jouer le son sans retard.

## Exigences

- **MAT-01** Les claviers MIDI USB branchés sont listés. Un seul est utilisé, et le choix est mémorisé.
- **MAT-02** Brancher ou débrancher un clavier émet `ClavierBranche` ou `ClavierDebranche`, sans relancer l'app.
- **MAT-03** Une note enfoncée ou relâchée devient une `NoteJouee` avec hauteur, force et heure. Un « note on » de force 0 est un relâchement.
- **MAT-04** La pédale (contrôleur 64) garde les notes tant qu'elle est enfoncée.
- **MAT-05** Le clavier du PC et la souris sur le clavier dessiné sont aussi des `SourceNotes`.
- **MAT-06** Une `SourceNotes` rejoue une partie enregistrée : c'est elle qui sert aux tests.
- **MAT-07** Enfoncer une touche joue un son de piano à queue dont le volume et le timbre suivent la force.
- **MAT-08** Relâcher une touche éteint la note en douceur, sauf avec la pédale.
- **MAT-09** Avec « Mon piano », Tok ne joue pas les notes de l'utilisateur, mais joue toujours l'autre main et le métronome.
- **MAT-10** Les sons sont chargés en mémoire avant de jouer. Aucune lecture sur le disque pendant le jeu.
- **MAT-11** Au moins 32 notes peuvent sonner ensemble.
- **MAT-12** Le chemin entre l'événement MIDI et l'ordre de jouer prend moins de 2 ms dans un test. Le retard réel est à noter dans `docs/A_TESTER.md`.
- **MAT-13** Sans clavier, sans carte son ou sans banque de sons, l'app reste utilisable et l'explique.

## Indications

- Paquets prévus : `flutter_midi_command` (événements typés, `NoteOnMessage`) et `flutter_soloud`.
- Banque prévue : Salamander Grand Piano, Yamaha C5, CC-BY 3.0, auteur Alexander Holm. Notes enregistrées toutes les tierces mineures, 16 niveaux de force. Écris un outil `tools/sounds.py` qui produit une version allégée : 4 niveaux de force, OGG, moins de 60 Mo en tout. Transpose les notes manquantes par la vitesse de lecture.
- Si le téléchargement est impossible, prends le piano FreePats (CC0, 2 niveaux de force, 32 Mo). Si c'est impossible aussi, écris une synthèse simple derrière le même port et note-le dans `docs/BLOCAGES.md`.
- Ajoute les crédits et la licence dans `app/assets/sons/`.
