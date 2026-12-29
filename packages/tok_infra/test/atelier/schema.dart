/// Vérifie [valeur] contre la partie de JSON Schema que `morceau.schema.json` utilise.
List<String> mistakes(Map<String, dynamic> schema, Object? value, [String folder = r'$']) {
  final found = <String>[];
  void require(bool real, String rule) {
    if (!real) found.add('$folder : $rule');
  }

  for (final MapEntry(key: rule, value: expected) in schema.entries) {
    switch (rule) {
      case 'type':
        require(switch (expected) {
          'object' => value is Map,
          'array' => value is List,
          'string' => value is String,
          'boolean' => value is bool,
          'integer' => value is int,
          'number' => value is num,
          _ => false,
        }, rule);
      case 'const':
        require(value == expected, rule);
      case 'enum':
        require((expected as List).contains(value), rule);
      case 'minimum':
        require((value as num) >= (expected as num), rule);
      case 'maximum':
        require((value as num) <= (expected as num), rule);
      case 'exclusiveMinimum':
        require((value as num) > (expected as num), rule);
      case 'minLength':
        require((value as String).length >= (expected as int), rule);
      case 'minItems':
        require((value as List).length >= (expected as int), rule);
      case 'required':
        for (final clef in expected as List) {
          require((value as Map).containsKey(clef), 'sans $clef');
        }
      case 'properties':
        final properties = expected as Map<String, dynamic>;
        for (final MapEntry(:key, :value) in (value as Map<String, dynamic>).entries) {
          final under = properties[key] as Map<String, dynamic>?;
          require(under != null, '$key est de trop');
          if (under != null) found.addAll(mistakes(under, value, '$folder.$key'));
        }
      case 'items':
        for (final (i, element) in (value as List).indexed) {
          found.addAll(mistakes(expected as Map<String, dynamic>, element, '$folder[$i]'));
        }
      case r'$schema' || 'title' || 'additionalProperties':
        break;
      default:
        require(false, 'règle inconnue $rule');
    }
  }
  return found;
}
