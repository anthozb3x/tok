import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domaine/tok_domaine.dart';
import 'package:tok_infra/tok_infra.dart';

import 'son_test.dart' show AssetsDuDepot;

/// La vraie bibliothèque audio. Une machine sans carte son donne un autre état, jamais une panne.
void main() {
  // SoLoud demande où sont les fichiers provisoires, et les tests n'ont pas de plugins.
  TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (_) async => Directory.systemTemp.path,
  );

  test('MAT-11 MAT-13 le vrai moteur charge la banque et joue 32 notes', () async {
    final piano = Piano(assets: AssetsDuDepot());
    addTearDown(piano.fermer);
    final etat = await piano.preparer();
    expect(etat, anyOf(EtatSon.pret, EtatSon.sansSortie));
    final voix = [for (var m = 40; m < 72; m++) piano.jouer(Hauteur(m), Force.moyenne)];
    expect(voix.nonNulls, hasLength(etat == EtatSon.pret ? 32 : 0));
    expect(voix.nonNulls.toSet(), hasLength(voix.nonNulls.length));
    for (final v in voix) {
      if (v != null) piano.relacher(v);
    }
    debugPrintSynchronously('moteur audio : ${etat.name}');
  });
}
