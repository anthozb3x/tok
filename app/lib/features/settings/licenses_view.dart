import 'package:flutter/foundation.dart' show LicenseRegistry;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';

import '../simple_screen.dart';
import '../navigation/navigation_view_model.dart';

/// The licenses Flutter gathers, and the ones Tok adds at launch.
final licensesProvider = FutureProvider.autoDispose<List<LongText>>((ref) async {
  final byPackage = <String, List<String>>{};
  await for (final license in LicenseRegistry.licenses) {
    final text = license.paragraphs.map((p) => p.text).join('\n');
    for (final package in license.packages) {
      byPackage.putIfAbsent(package, () => []).add(text);
    }
  }
  // What Tok ships itself comes before the libraries.
  int rank(String name) => name.startsWith('Tok, ') ? 0 : 1;
  final names = byPackage.keys.toList()
    ..sort((a, b) => rank(a) != rank(b) ? rank(a) - rank(b) : a.compareTo(b));
  return [
    for (final name in names)
      (title: rank(name) == 0 ? tr(name) : name, text: byPackage[name]!.join('\n\n')),
  ];
});

class LicensesView extends ConsumerWidget {
  const LicensesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void back() =>
        ref.read(navigationProvider.notifier).go(const SettingsLocation(SettingsPage.about));
    return simpleScreen(
      name: tr('Licenses'),
      header: const TokHeader(tab: Tab.settings),
      top: 92,
      space: 16,
      title: ScreenTitle(tr('Thanks to them.'), size: 72),
      details: [TextList(texts: ref.watch(licensesProvider).value ?? const [])],
      piano: null,
      labels: [KeyLabel(pianoKey: 47, text: tr('To the settings'), main: true, action: back)],
      back: back,
    );
  }
}
