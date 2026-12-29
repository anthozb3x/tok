import 'package:flutter/foundation.dart' show LicenseRegistry;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';

import '../ecran_simple.dart';
import '../navigation/navigation_view_model.dart';

/// Les licences que Flutter rassemble, et celles que Tok ajoute au lancement.
final licencesProvider = FutureProvider.autoDispose<List<TexteLong>>((ref) async {
  final parPaquet = <String, List<String>>{};
  await for (final licence in LicenseRegistry.licenses) {
    final texte = licence.paragraphs.map((p) => p.text).join('\n');
    for (final paquet in licence.packages) {
      parPaquet.putIfAbsent(paquet, () => []).add(texte);
    }
  }
  // Ce que Tok livre lui-même passe devant les bibliothèques.
  int rang(String nom) => nom.startsWith('Tok, ') ? 0 : 1;
  final noms = parPaquet.keys.toList()
    ..sort((a, b) => rang(a) != rang(b) ? rang(a) - rang(b) : a.compareTo(b));
  return [for (final nom in noms) (titre: nom, texte: parPaquet[nom]!.join('\n\n'))];
});

class LicencesVue extends ConsumerWidget {
  const LicencesVue({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void retour() =>
        ref.read(navigationProvider.notifier).aller(const LieuReglages(PageDeReglages.aPropos));
    return ecranSimple(
      nom: 'Licences',
      entete: const EnteteTok(onglet: Onglet.reglages),
      haut: 92,
      espace: 16,
      titre: const TitreEcran('Merci à eux.', taille: 72),
      details: [ListeDeTextes(textes: ref.watch(licencesProvider).value ?? const [])],
      piano: null,
      etiquettes: [Etiquette(touche: 47, texte: 'Aux réglages', principale: true, action: retour)],
      retour: retour,
    );
  }
}
