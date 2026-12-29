import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_tok.dart';
import 'composition/composition.dart';
import 'composition/licences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  declarerLesLicences();
  runApp(ProviderScope(overrides: await composer(), child: const AppTok()));
}
