import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../navigation/navigation_view_model.dart';
import '../reglages/reglages_view_model.dart';
import '../services.dart';

enum Etape { bienvenue, brancher, grave, aigue }

@immutable
class EtatAccueil {
  const EtatAccueil(this.etape, {this.grave, this.tropCourt = false});
  final Etape etape;

  /// La touche la plus grave, une fois jouée.
  final Hauteur? grave;

  /// La dernière touche jouée ne peut pas être la plus aiguë.
  final bool tropCourt;
}

final accueilProvider = NotifierProvider<AccueilViewModel, EtatAccueil>(AccueilViewModel.new);

/// Bienvenue, brancher le clavier, le régler. Chaque étape peut être passée.
class AccueilViewModel extends Notifier<EtatAccueil> {
  Duration _depuis = Duration.zero;

  @override
  EtatAccueil build() {
    final abonnement = ref.read(sourceNotesProvider).gestes.listen(_recevoir);
    ref.onDispose(abonnement.cancel);
    return const EtatAccueil(Etape.bienvenue);
  }

  NavigationViewModel get _navigation => ref.read(navigationProvider.notifier);

  void commencer() => _passerA(Etape.brancher);
  void regler() => _passerA(Etape.grave);

  /// Revenir à une étape depuis les réglages ou l'entête.
  void refaire(Etape etape) {
    _passerA(etape);
    _navigation.aller(const LieuAccueil());
  }

  void _passerA(Etape etape) {
    _depuis = ref.read(horlogeProvider).maintenant;
    state = EtatAccueil(etape);
  }

  void _recevoir(Geste geste) {
    // La touche qui a ouvert cette étape n'y répond pas.
    if (geste is! NoteJouee || !geste.enfoncee || geste.heure <= _depuis) return;
    switch (state) {
      case EtatAccueil(etape: Etape.grave):
        _depuis = geste.heure;
        state = EtatAccueil(Etape.aigue, grave: geste.hauteur);
      case EtatAccueil(etape: Etape.aigue, :final grave?):
        if (geste.hauteur.midi - grave.midi < EtendueClavier.minimum) {
          state = EtatAccueil(Etape.aigue, grave: grave, tropCourt: true);
        } else {
          terminer(etendue: EtendueClavier(grave, geste.hauteur));
        }
      case _:
    }
  }

  /// Garde l'étendue si elle est connue, et retourne d'où l'on vient.
  void terminer({EtendueClavier? etendue}) {
    final premiereFois = !ref.read(reglagesProvider).accueilVu;
    ref.read(reglagesProvider.notifier).changer((r) => r.copie(etendue: etendue, accueilVu: true));
    state = const EtatAccueil(Etape.bienvenue);
    _navigation.aller(premiereFois ? const LieuRepertoire() : const LieuReglages());
  }
}
