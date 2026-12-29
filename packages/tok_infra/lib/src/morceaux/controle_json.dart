import 'package:tok_domaine/tok_domaine.dart';

const _statuts = {
  'a_verifier': StatutDeDoute.aVerifier,
  'validee': StatutDeDoute.validee,
  'corrigee': StatutDeDoute.corrigee,
};

/// Lit `controle.json`. Lève une [FormatException] s'il est abîmé.
Relecture lireControleJson(Object? contenu) => switch (contenu) {
  null => const Relecture(),
  {'doutes': final List<dynamic> doutes} => Relecture(
    [for (final d in doutes) _lire(d)],
    [
      for (final p in contenu['pages'] as List<dynamic>? ?? const [])
        if (p is int) p,
    ],
  ),
  _ => throw const FormatException('controle.json abîmé'),
};

Doute _lire(dynamic d) => switch (d) {
  {
    'genre': final String genre,
    'mesure': final int mesure,
    'main': final String main,
    'statut': final String statut,
  } =>
    Doute(
      genre: GenreDeDoute.values.asNameMap()[genre] ?? GenreDeDoute.signale,
      mesure: mesure,
      main: Main.values.asNameMap()[main] ?? Main.droite,
      statut: _statuts[statut] ?? StatutDeDoute.aVerifier,
      trouve: _beat(d['trouve']),
      attendu: _beat(d['attendu']),
      note: switch (d['note']) {
        final String id when id.isNotEmpty => IdNote(id),
        _ => null,
      },
    ),
  _ => throw const FormatException('doute abîmé'),
};

Beat? _beat(Object? v) => v is num && v >= 0 ? Beat(v) : null;

Map<String, Object> ecrireControleJson(Relecture relecture) => {
  'version': 1,
  if (relecture.pages.isNotEmpty) 'pages': relecture.pages,
  'doutes': [
    for (final d in relecture.doutes)
      {
        'genre': d.genre.name,
        'mesure': d.mesure,
        'main': d.main.name,
        'statut': _statuts.entries.firstWhere((s) => s.value == d.statut).key,
        'trouve': ?d.trouve?.valeur,
        'attendu': ?d.attendu?.valeur,
        'note': ?d.note?.valeur,
      },
  ],
};
