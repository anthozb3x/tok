/// Tok's own words in several languages. The English text is the key, so the code reads in
/// English and a missing translation still says something.
library;

/// The texts of a language other than English.
class Catalog {
  const Catalog({required this.texts, required this.isPlural});

  /// By English text. `{0}`, `{1}`… stand for the values.
  final Map<String, String> texts;

  /// Whether this language says [count] things in the plural.
  final bool Function(int count) isPlural;
}

abstract final class Translation {
  static Catalog? _catalog;

  /// The English texts asked for without a translation. For the tests.
  static final missing = <String>{};

  /// Speaks the language of [catalog], or English with `null`.
  static void use(Catalog? catalog) => _catalog = catalog;
}

/// [text] in the current language, with its values.
String tr(String text, [List<Object?> values = const []]) {
  final catalog = Translation._catalog;
  final found = catalog?.texts[text];
  if (catalog != null && found == null) Translation.missing.add(text);
  return (found ?? text).replaceAllMapped(
    RegExp(r'\{(\d)\}'),
    (m) => '${values[int.parse(m[1]!)]}',
  );
}

/// [one] or [many] in the current language. `{0}` is the count, the other values follow.
String trn(int count, String one, String many, [List<Object?> values = const []]) {
  final plural = Translation._catalog?.isPlural(count) ?? count != 1;
  return tr(plural ? many : one, [count, ...values]);
}
