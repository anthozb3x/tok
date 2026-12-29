import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../repertoire/repertoire_view_model.dart';
import '../services.dart';

@immutable
class EtatProgres {
  const EtatProgres({
    required this.morceaux,
    required this.semaine,
    this.dernier,
    this.abimes = const [],
  });

  /// Le dernier joué d'abord, puis les plus avancés.
  final List<Rangement> morceaux;
  final List<(DateTime, Duration)> semaine;
  final Rangement? dernier;

  /// Les fichiers illisibles que Tok a mis de côté.
  final List<String> abimes;

  int get graves => morceaux.fold(0, (n, m) => n + m.disque.graves);
  Duration get total => semaine.fold(Duration.zero, (t, j) => t + j.$2);
  bool get vide => graves == 0 && total == Duration.zero;
}

/// Relu à chaque visite : on vient souvent de jouer.
final progresProvider = AsyncNotifierProvider.autoDispose<ProgresViewModel, EtatProgres>(
  ProgresViewModel.new,
);

class ProgresViewModel extends AsyncNotifier<EtatProgres> {
  @override
  Future<EtatProgres> build() async {
    final depot = ref.read(depotProgressionProvider);
    final morceaux = await ref.read(listerRepertoireProvider)();
    final temps = await depot.temps();
    final id = await depot.dernierMorceau();
    final dernier = morceaux.where((m) => m.fiche.id == id).firstOrNull;
    int rang(Rangement m) => m == dernier ? 1 << 20 : m.disque.graves;
    return EtatProgres(
      morceaux: [...morceaux]..sort((a, b) => rang(b) - rang(a)),
      semaine: temps.semaine(ref.read(calendrierProvider).aujourdhui),
      dernier: dernier,
      abimes: depot.abimes,
    );
  }

  /// Ouvre un morceau à son premier passage non gravé.
  Future<void> ouvrir(Rangement morceau) =>
      ref.read(repertoireProvider.notifier).ouvrirCelui(morceau.fiche.id);
}
