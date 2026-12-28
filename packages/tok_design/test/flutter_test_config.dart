import 'dart:async';

import 'galerie/preparation.dart';

Future<void> testExecutable(FutureOr<void> Function() tests) async {
  await chargerPolices();
  await tests();
}
