import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/composition/licences.dart';

void main() {
  test('REG-07 tout ce qui est livré a sa licence', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    declarerLesLicences();
    final paquets = <String>{};
    await for (final l in LicenseRegistry.licenses) {
      paquets.addAll(l.packages);
      if (l.packages.first.contains('Verovio')) {
        expect(l.paragraphs.map((p) => p.text).join(), contains('LESSER GENERAL PUBLIC'));
      }
    }
    for (final attendu in ['sons du piano', 'Bricolage', 'Onest', 'Leipzig', 'Verovio', 'Python']) {
      expect(paquets.any((p) => p.contains(attendu)), isTrue, reason: attendu);
    }
  });
}
