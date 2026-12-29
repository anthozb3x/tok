import 'package:flutter_test/flutter_test.dart';

import 'gallery/gallery.dart';
import 'gallery/preparation.dart';

void main() {
  group('DES-10 DES-14 la galerie correspond aux images de référence :', () {
    for (final MapEntry(key: name, value: showcase) in gallery.entries) {
      testWidgets(name, (tester) async {
        adjust(tester, showcase.size);
        await tester.pumpWidget(frame(showcase.child, inverse: showcase.inverse));
        await tester.pump(const Duration(milliseconds: 800));
        await compare(name);
      });
    }
  });
}
