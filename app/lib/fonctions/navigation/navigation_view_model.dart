import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services.dart';

/// Où l'on est dans l'app.
sealed class Lieu {
  const Lieu();
}

final class LieuMorceau extends Lieu {
  const LieuMorceau();
}

final class LieuRepertoire extends Lieu {
  const LieuRepertoire();
}

/// Choisir un fichier, suivre l'import, puis « C'est prêt. »
final class LieuImport extends Lieu {
  const LieuImport();
}

/// Préparer des photos avant de les lire.
final class LieuPhoto extends Lieu {
  const LieuPhoto();
}

/// Vérifier et corriger les mesures douteuses du morceau ouvert.
final class LieuControle extends Lieu {
  const LieuControle();
}

final class LieuProgres extends Lieu {
  const LieuProgres();
}

/// Le premier lancement, et ses étapes quand on les refait depuis les réglages.
final class LieuAccueil extends Lieu {
  const LieuAccueil();
}

enum PageDeReglages {
  clavier('Clavier'),
  son('Son'),
  jeu('Jeu'),
  aPropos('À propos');

  const PageDeReglages(this.titre);
  final String titre;
}

final class LieuReglages extends Lieu {
  const LieuReglages([this.page = PageDeReglages.clavier]);
  final PageDeReglages page;
}

final class LieuLicences extends Lieu {
  const LieuLicences();
}

final navigationProvider = NotifierProvider<NavigationViewModel, Lieu>(NavigationViewModel.new);

class NavigationViewModel extends Notifier<Lieu> {
  @override
  Lieu build() =>
      ref.watch(reglagesDeDepartProvider).accueilVu ? const LieuRepertoire() : const LieuAccueil();

  void aller(Lieu lieu) => state = lieu;

  /// Un onglet de l'entête, par son nom.
  void ouvrirOnglet(String onglet) => state = switch (onglet) {
    'morceau' => const LieuMorceau(),
    'progres' => const LieuProgres(),
    'reglages' => const LieuReglages(),
    _ => const LieuRepertoire(),
  };
}
