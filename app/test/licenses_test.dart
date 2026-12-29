import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/composition/licenses.dart';

void main() {
  test('REG-07 tout ce qui est livré a sa licence', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    registerLicenses();
    final packages = <String>{};
    await for (final l in LicenseRegistry.licenses) {
      packages.addAll(l.packages);
      if (l.packages.first.contains('Verovio')) {
        expect(l.paragraphs.map((p) => p.text).join(), contains('LESSER GENERAL PUBLIC'));
      }
    }
    for (final expected in [
      'sons du piano',
      'Bricolage',
      'Onest',
      'Leipzig',
      'Verovio',
      'Python',
    ]) {
      expect(packages.any((p) => p.contains(expected)), isTrue, reason: expected);
    }
  });
}
