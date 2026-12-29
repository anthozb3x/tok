import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the real fonts: without them, tests only show squares.
Future<void> testExecutable(FutureOr<void> Function() tests) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const fonts = {
    'Bricolage Grotesque': 'BricolageGrotesque',
    'Onest': 'Onest',
    'Leipzig': 'Leipzig',
  };
  for (final MapEntry(key: family, value: file) in fonts.entries) {
    final octets = rootBundle.load('packages/tok_design/fonts/$file.ttf');
    await (FontLoader('packages/tok_design/$family')..addFont(octets)).load();
  }
  await tests();
}
