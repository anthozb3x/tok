/// Vérifie [valeur] contre la partie de JSON Schema que `morceau.schema.json` utilise.
List<String> fautes(Map<String, dynamic> schema, Object? valeur, [String ou = r'$']) {
  final trouvees = <String>[];
  void exiger(bool vrai, String regle) {
    if (!vrai) trouvees.add('$ou : $regle');
  }

  for (final MapEntry(key: regle, value: attendu) in schema.entries) {
    switch (regle) {
      case 'type':
        exiger(switch (attendu) {
          'object' => valeur is Map,
          'array' => valeur is List,
          'string' => valeur is String,
          'boolean' => valeur is bool,
          'integer' => valeur is int,
          'number' => valeur is num,
          _ => false,
        }, regle);
      case 'const':
        exiger(valeur == attendu, regle);
      case 'enum':
        exiger((attendu as List).contains(valeur), regle);
      case 'minimum':
        exiger((valeur as num) >= (attendu as num), regle);
      case 'maximum':
        exiger((valeur as num) <= (attendu as num), regle);
      case 'exclusiveMinimum':
        exiger((valeur as num) > (attendu as num), regle);
      case 'minLength':
        exiger((valeur as String).length >= (attendu as int), regle);
      case 'minItems':
        exiger((valeur as List).length >= (attendu as int), regle);
      case 'required':
        for (final cle in attendu as List) {
          exiger((valeur as Map).containsKey(cle), 'sans $cle');
        }
      case 'properties':
        final proprietes = attendu as Map<String, dynamic>;
        for (final MapEntry(:key, :value) in (valeur as Map<String, dynamic>).entries) {
          final sous = proprietes[key] as Map<String, dynamic>?;
          exiger(sous != null, '$key est de trop');
          if (sous != null) trouvees.addAll(fautes(sous, value, '$ou.$key'));
        }
      case 'items':
        for (final (i, element) in (valeur as List).indexed) {
          trouvees.addAll(fautes(attendu as Map<String, dynamic>, element, '$ou[$i]'));
        }
      case r'$schema' || 'title' || 'additionalProperties':
        break;
      default:
        exiger(false, 'règle inconnue $regle');
    }
  }
  return trouvees;
}
