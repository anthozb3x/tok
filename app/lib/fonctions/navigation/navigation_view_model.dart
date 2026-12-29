import 'package:flutter_riverpod/flutter_riverpod.dart';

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

final navigationProvider = NotifierProvider<NavigationViewModel, Lieu>(NavigationViewModel.new);

class NavigationViewModel extends Notifier<Lieu> {
  @override
  Lieu build() => const LieuRepertoire();

  void aller(Lieu lieu) => state = lieu;

  /// Un onglet de l'entête, par son nom.
  void ouvrirOnglet(String onglet) => state = switch (onglet) {
    'morceau' => const LieuMorceau(),
    _ => const LieuRepertoire(),
  };
}
