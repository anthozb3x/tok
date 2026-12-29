import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';

import 'cadre/ambiance_du_joueur.dart';
import 'cadre/zone_de_depot.dart';
import 'fonctions/accueil/accueil_vue.dart';
import 'fonctions/controle/controle_vue.dart';
import 'fonctions/import/import_vue.dart';
import 'fonctions/morceau/morceau_vue.dart';
import 'fonctions/navigation/navigation_view_model.dart';
import 'fonctions/photo/photo_vue.dart';
import 'fonctions/progres/progres_vue.dart';
import 'fonctions/reglages/licences_vue.dart';
import 'fonctions/reglages/reglages_view_model.dart';
import 'fonctions/reglages/reglages_vue.dart';
import 'fonctions/repertoire/repertoire_vue.dart';

/// L'app : un seul écran à la fois, choisi par la navigation.
class AppTok extends ConsumerWidget {
  const AppTok({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final immobile = ref.watch(reglagesProvider.select((r) => r.moinsDAnimations));
    return WidgetsApp(
      title: 'Tok',
      color: Tons.papier,
      debugShowCheckedModeBanner: false,
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      builder: (context, _) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          // Sans choix de l'utilisateur, on suit le système.
          data: media.copyWith(disableAnimations: immobile ?? media.disableAnimations),
          child: Overlay.wrap(
            child: const ZoneDeDepot(enfant: AmbianceDuJoueur(enfant: _LieuActuel())),
          ),
        );
      },
    );
  }
}

class _LieuActuel extends ConsumerWidget {
  const _LieuActuel();

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(navigationProvider)) {
    LieuMorceau() => const MorceauVue(),
    LieuRepertoire() => const RepertoireVue(),
    LieuImport() => const ImportVue(),
    LieuPhoto() => const PhotoVue(),
    LieuControle() => const ControleVue(),
    LieuProgres() => const ProgresVue(),
    LieuAccueil() => const AccueilVue(),
    LieuReglages(:final page) => ReglagesVue(page: page),
    LieuLicences() => const LicencesVue(),
  };
}
