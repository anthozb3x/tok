import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Charge les vraies polices : sans elles, les tests n'affichent que des carrés.
Future<void> testExecutable(FutureOr<void> Function() tests) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const polices = {
    'Bricolage Grotesque': 'BricolageGrotesque',
    'Onest': 'Onest',
    'Leipzig': 'Leipzig',
  };
  for (final MapEntry(key: famille, value: fichier) in polices.entries) {
    final octets = rootBundle.load('packages/tok_design/fonts/$fichier.ttf');
    await (FontLoader('packages/tok_design/$famille')..addFont(octets)).load();
  }
  await tests();
}
