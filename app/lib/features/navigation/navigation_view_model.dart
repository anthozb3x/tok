import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services.dart';

/// Où l'on est dans l'app.
sealed class Location {
  const Location();
}

final class PieceLocation extends Location {
  const PieceLocation();
}

final class RepertoireLocation extends Location {
  const RepertoireLocation();
}

/// Choisir un fichier, suivre l'import, puis « C'est prêt. »
final class ImportLocation extends Location {
  const ImportLocation();
}

/// Préparer des photos avant de les lire.
final class PhotoLocation extends Location {
  const PhotoLocation();
}

/// Vérifier et corriger les mesures douteuses du morceau ouvert.
final class ReviewLocation extends Location {
  const ReviewLocation();
}

final class ProgressLocation extends Location {
  const ProgressLocation();
}

/// Le premier lancement, et ses étapes quand on les refait depuis les réglages.
final class WelcomeLocation extends Location {
  const WelcomeLocation();
}

enum SettingsPage {
  keyboard('Clavier'),
  sound('Son'),
  game('Jeu'),
  about('À propos');

  const SettingsPage(this.title);
  final String title;
}

final class SettingsLocation extends Location {
  const SettingsLocation([this.page = SettingsPage.keyboard]);
  final SettingsPage page;
}

final class LicensesLocation extends Location {
  const LicensesLocation();
}

final navigationProvider = NotifierProvider<NavigationViewModel, Location>(NavigationViewModel.new);

class NavigationViewModel extends Notifier<Location> {
  @override
  Location build() => ref.watch(startSettingsProvider).welcomeSeen
      ? const RepertoireLocation()
      : const WelcomeLocation();

  void go(Location location) => state = location;

  /// Un onglet de l'entête, par son nom.
  void openTab(String tab) => state = switch (tab) {
    'piece' => const PieceLocation(),
    'progress' => const ProgressLocation(),
    'settings' => const SettingsLocation(),
    _ => const RepertoireLocation(),
  };
}
