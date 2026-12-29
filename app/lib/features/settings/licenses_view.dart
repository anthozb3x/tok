import 'package:flutter/foundation.dart' show LicenseRegistry;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';

import '../simple_screen.dart';
import '../navigation/navigation_view_model.dart';

/// Les licences que Flutter rassemble, et celles que Tok ajoute au lancement.
final licensesProvider = FutureProvider.autoDispose<List<LongText>>((ref) async {
  final byPackage = <String, List<String>>{};
  await for (final license in LicenseRegistry.licenses) {
    final text = license.paragraphs.map((p) => p.text).join('\n');
    for (final package in license.packages) {
      byPackage.putIfAbsent(package, () => []).add(text);
    }
  }
  // Ce que Tok livre lui-même passe devant les bibliothèques.
  int rank(String name) => name.startsWith('Tok, ') ? 0 : 1;
  final names = byPackage.keys.toList()
    ..sort((a, b) => rank(a) != rank(b) ? rank(a) - rank(b) : a.compareTo(b));
  return [for (final name in names) (title: name, text: byPackage[name]!.join('\n\n'))];
});

class LicensesView extends ConsumerWidget {
  const LicensesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void back() =>
        ref.read(navigationProvider.notifier).go(const SettingsLocation(SettingsPage.about));
    return simpleScreen(
      name: 'Licences',
      header: const TokHeader(tab: Tab.settings),
      top: 92,
      space: 16,
      title: const ScreenTitle('Merci à eux.', size: 72),
      details: [TextList(texts: ref.watch(licensesProvider).value ?? const [])],
      piano: null,
      labels: [KeyLabel(pianoKey: 47, text: 'Aux réglages', main: true, action: back)],
      back: back,
    );
  }
}
