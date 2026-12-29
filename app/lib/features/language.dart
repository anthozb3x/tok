import 'dart:convert';

import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/translation.dart';
import 'package:tok_domain/tok_domain.dart';

/// The content of `assets/translations/fr.json`, read at launch.
final frenchProvider = Provider<Catalog>((_) => throw UnimplementedError('service not provided'));

/// Reads French texts, by English text.
Catalog readFrench(String json) => Catalog(
  texts: (jsonDecode(json) as Map<String, dynamic>).cast<String, String>(),
  // In French, zero is singular.
  isPlural: (count) => count > 1,
);

/// The chosen language, or the system's. Tok speaks English to whoever does not speak French.
Language spokenLanguage(Settings settings) =>
    settings.language ??
    (WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'fr'
        ? Language.french
        : Language.english);

/// The note names to tell the user, even if they chose not to write any on the keys.
NoteNames spokenNames(Settings settings) =>
    settings.names == NoteNames.none ? spokenLanguage(settings).noteNames : settings.names;
