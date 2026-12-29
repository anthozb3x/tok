# Plan : partition

- Domaine (`partition/`) : objets valeur en types d'extension (vérifiés à la construction, sans coût), `Morceau`, `Passage`, `Note`, et `assembler` qui applique liaisons, petites notes et pédale.
- Infra (`lecture/`) : `LecteurFichiers` choisit selon l'extension. MusicXML avec `xml` 7, `.mxl` avec `archive` 4, MIDI lu par un petit lecteur maison (150 lignes, pas de dépendance).
- Le résultat est un `ResultatImport` : `ImportReussi` ou `EchecImport`. Aucune exception ne sort.
- Une note sans `id` reçoit `t<partie>-<mesure>-<rang>`. L'atelier suit la même règle.
- Une mesure est désignée par son rang, pas par le numéro écrit : c'est aussi ce que fait Verovio.

Risque : les MusicXML exotiques. Reprises et transpositions ne sont pas dépliées (voir DECISIONS).
