# 02. Partition

## But

Le domaine de la partition : lire un MusicXML ou un MIDI et en tirer un `Morceau` découpé en passages.

## Exigences

- **PAR-01** Un `.musicxml` devient un `Morceau` : titre, compositeur, tempo, mesures et notes (hauteur, main, mesure, début, durée), avec les temps en noires.
- **PAR-02** `backup`, `forward`, accords, voix et changements de `divisions` donnent les bons débuts de note.
- **PAR-03** Les notes liées forment une seule note, dont la durée est la somme. Les `id` des notes absorbées sont gardés, pour colorer toute la liaison.
- **PAR-04** La portée 1 est la main droite, la portée 2 la main gauche. Avec deux parties, la première est la main droite.
- **PAR-05** Les petites notes sont marquées comme telles, placées juste avant leur note et jamais exigées en jeu.
- **PAR-06** La pédale allonge la résonance des notes, sans changer leur durée écrite.
- **PAR-07** Un `.mxl` (compressé) se lit comme un `.musicxml`.
- **PAR-08** Un `.mid` devient un `Morceau`. La piste la plus aiguë en moyenne est la main droite. Avec une seule piste, la séparation se fait au do 60. Le canal 10 est ignoré. Les débuts sont arrondis au 1/24 de noire.
- **PAR-09** Sans tempo dans le fichier, le tempo est 100 pour un MusicXML et 120 pour un MIDI.
- **PAR-10** Un morceau est découpé en passages de 4 mesures. Le dernier peut être plus court.
- **PAR-11** Un fichier illisible, vide ou sans note donne un `EchecImport` avec une raison claire, jamais une exception non gérée.
- **PAR-12** `morceaux/ode-a-la-joie/source.musicxml` donne 81 notes, 16 mesures, 4 passages, tempo 100, avec 15, 15, 17 et 15 notes main droite et 4, 5, 5 et 5 notes main gauche.
- **PAR-13** Chaque note a un `id` stable : lire deux fois le même fichier donne les mêmes `id`.

## Indications

- La lecture d'un XML demande un paquet technique : le domaine définit les entités et l'interface, la lecture vit dans `tok_infra`. L'assemblage (liaisons, mains, passages) reste dans le domaine et se teste sans XML.
- Écris les petits fichiers de test à la main, un cas par fichier.
