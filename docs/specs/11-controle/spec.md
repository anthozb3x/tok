# 11. Contrôle et correction

## But

Repérer les mesures douteuses et les corriger, sans jamais inventer.

## Référence

Écrans `18-verifier-une-mesure` et `19-corriger-une-mesure`.

Chaque écran existe en code (`docs/design/html/`) et en image (`docs/design/ecrans/`).

## Exigences

- **CTL-01** Une mesure dont la durée d'une voix ne correspond pas au chiffrage crée un doute « rythme », avec la durée trouvée et la durée attendue.
- **CTL-02** Une levée au début et sa mesure de fin complémentaire ne créent pas de doute.
- **CTL-03** Une altération isolée, hors de la tonalité, crée un doute « altération » pour un morceau lu depuis une photo.
- **CTL-04** Un doute a un statut : `a_verifier`, `validee` ou `corrigee`.
- **CTL-05** Un passage qui contient un doute à vérifier reste jouable, mais ne peut pas être gravé. L'app dit pourquoi et mène à la vérification.
- **CTL-06** L'écran de vérification montre la mesure lue, la raison et la photo d'origine si elle existe. On peut l'écouter, la valider ou la corriger.
- **CTL-07** Pour corriger, on choisit une note, on joue la bonne sur le clavier et on choisit sa durée. On peut aussi mettre un silence, ajouter ou supprimer une note.
- **CTL-08** Une correction met à jour `source.musicxml` et `morceau.json`, refait les dessins et garde les `id` des autres notes et les prises des autres passages.
- **CTL-09** On peut annuler une correction.
- **CTL-10** Pendant le jeu ou l'écoute, « Cette note est fausse » crée un doute sur la mesure.
- **CTL-11** L'Ode à la joie ne crée aucun doute. Une copie avec une noire changée en croche en crée un seul, sur la bonne mesure.
