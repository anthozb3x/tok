import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services.dart';

/// Where we are in the app.
sealed class Location {
  const Location();
}

final class PieceLocation extends Location {
  const PieceLocation();
}

final class RepertoireLocation extends Location {
  const RepertoireLocation();
}

/// Choose a file, follow the import, then "It's ready."
final class ImportLocation extends Location {
  const ImportLocation();
}

/// Prepare photos before reading them.
final class PhotoLocation extends Location {
  const PhotoLocation();
}

/// Check and correct the doubtful measures of the open piece.
final class ReviewLocation extends Location {
  const ReviewLocation();
}

final class ProgressLocation extends Location {
  const ProgressLocation();
}

/// The first launch, and its stages when redone from the settings.
final class WelcomeLocation extends Location {
  const WelcomeLocation();
}

enum SettingsPage {
  keyboard('Keyboard'),
  sound('Sound'),
  game('Playing'),
  about('About');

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

  /// A tab of the header, by its name.
  void openTab(String tab) => state = switch (tab) {
    'piece' => const PieceLocation(),
    'progress' => const ProgressLocation(),
    'settings' => const SettingsLocation(),
    _ => const RepertoireLocation(),
  };
}
