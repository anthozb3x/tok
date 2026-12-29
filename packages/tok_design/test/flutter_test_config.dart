import 'dart:async';

import 'gallery/preparation.dart';

Future<void> testExecutable(FutureOr<void> Function() tests) async {
  await loadFonts();
  await tests();
}
