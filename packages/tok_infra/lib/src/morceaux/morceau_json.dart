import 'dart:convert';

import 'package:tok_domaine/tok_domaine.dart';

/// La version de `morceau.json` que l'app comprend.
const versionMorceau = 1;

typedef MorceauLu = ({Morceau morceau, bool dessins});

/// Lit le `morceau.json` de l'atelier. Lève une [FormatException] s'il est abîmé.
MorceauLu lireMorceauJson(String texte) {
  if (jsonDecode(texte) case {
    'version': versionMorceau,
    'titre': final String titre,
    'compositeur': final String compositeur,
    'tempo': final num tempo,
    'dessins': final bool dessins,
    'mesures': final List<dynamic> mesures,
    'notes': final List<dynamic> notes,
  }) {
    final morceau = Morceau(
      titre: titre,
      compositeur: compositeur,
      tempo: Tempo(tempo),
      mesures: mesures.map(_mesure).toList(),
      notes: notes.map(_note).toList(),
    );
    return (morceau: morceau, dessins: dessins);
  }
  throw const FormatException('morceau.json ne suit pas le schéma');
}

Mesure _mesure(dynamic m) => switch (m) {
  {
    'numero': final int numero,
    'debut': final num debut,
    'duree': final num duree,
    'temps': final int temps,
    'unite': final int unite,
  } =>
    Mesure(numero: numero, debut: Beat(debut), duree: Beat(duree), temps: temps, unite: unite),
  _ => throw const FormatException('mesure abîmée'),
};

Note _note(dynamic n) => switch (n) {
  {
    'id': final String id,
    'midi': final int midi,
    'main': final String main,
    'mesure': final int mesure,
    'debut': final num debut,
    'duree': final num duree,
  } =>
    Note(
      id: IdNote(id),
      hauteur: Hauteur(midi),
      main: Main.values.byName(main),
      mesure: mesure,
      debut: Beat(debut),
      duree: Beat(duree),
      resonance: switch (n['resonance']) {
        final num r => Beat(r),
        _ => null,
      },
      petite: n['petite'] == true,
      liees: [for (final l in n['liees'] as List<dynamic>? ?? const []) IdNote('$l')],
    ),
  _ => throw const FormatException('note abîmée'),
};
