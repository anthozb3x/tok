import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_tok.dart';
import 'composition/composition.dart';
import 'composition/licenses.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerLicenses();
  runApp(ProviderScope(overrides: await compose(), child: const AppTok()));
}
