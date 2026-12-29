import 'package:flutter_test/flutter_test.dart';

import 'galerie/galerie.dart';
import 'galerie/preparation.dart';

void main() {
  group('DES-10 DES-14 la galerie correspond aux images de référence :', () {
    for (final MapEntry(key: nom, value: vitrine) in galerie.entries) {
      testWidgets(nom, (tester) async {
        regler(tester, vitrine.taille);
        await tester.pumpWidget(cadre(vitrine.enfant, inverse: vitrine.inverse));
        await tester.pump(const Duration(milliseconds: 800));
        await comparer(nom);
      });
    }
  });
}
