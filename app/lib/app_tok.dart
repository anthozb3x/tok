import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' show Language;

import 'shell/player_ambience.dart';
import 'shell/drop_zone.dart';
import 'features/welcome/welcome_view.dart';
import 'features/review/review_view.dart';
import 'features/import/import_view.dart';
import 'features/piece/piece_view.dart';
import 'features/language.dart';
import 'features/navigation/navigation_view_model.dart';
import 'features/photo/photo_view.dart';
import 'features/progress/progress_view.dart';
import 'features/settings/licenses_view.dart';
import 'features/settings/settings_view_model.dart';
import 'features/settings/settings_view.dart';
import 'features/repertoire/repertoire_view.dart';

/// The app: one screen at a time, chosen by the navigation.
class AppTok extends ConsumerWidget {
  const AppTok({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final still = ref.watch(settingsProvider.select((r) => r.reducedMotion));
    final language = ref.watch(settingsProvider.select(spokenLanguage));
    Translation.use(switch (language) {
      Language.french => ref.watch(frenchProvider),
      Language.english => null,
    });
    return WidgetsApp(
      // Another language rebuilds every text, even the constant ones.
      key: ValueKey(language),
      title: 'Tok',
      color: Tones.paper,
      debugShowCheckedModeBanner: false,
      locale: Locale(language == Language.french ? 'fr' : 'en'),
      supportedLocales: const [Locale('fr'), Locale('en')],
      builder: (context, _) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          // Until the user chooses, we follow the system.
          data: media.copyWith(disableAnimations: still ?? media.disableAnimations),
          child: Overlay.wrap(
            child: const DropZone(child: PlayerAmbience(child: _CurrentLocation())),
          ),
        );
      },
    );
  }
}

class _CurrentLocation extends ConsumerWidget {
  const _CurrentLocation();

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(navigationProvider)) {
    PieceLocation() => const PieceView(),
    RepertoireLocation() => const RepertoireView(),
    ImportLocation() => const ImportView(),
    PhotoLocation() => const PhotoView(),
    ReviewLocation() => const ReviewView(),
    ProgressLocation() => const ProgressView(),
    WelcomeLocation() => const WelcomeView(),
    SettingsLocation(:final page) => SettingsView(page: page),
    LicensesLocation() => const LicensesView(),
  };
}
