import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../services.dart';

sealed class EtatRetard {
  const EtatRetard();
}

final class RetardInconnu extends EtatRetard {
  const RetardInconnu();
}

final class RetardAttendu extends EtatRetard {
  const RetardAttendu();
}

final class RetardMesure extends EtatRetard {
  const RetardMesure(this.duree);
  final Duration duree;
}

final retardProvider = NotifierProvider.autoDispose<RetardViewModel, EtatRetard>(
  RetardViewModel.new,
);

/// Mesure le temps entre une touche et son départ vers la carte son.
/// Le son part avant que ce ViewModel reçoive la note : l'écart mesuré le comprend.
class RetardViewModel extends Notifier<EtatRetard> {
  @override
  EtatRetard build() {
    final abonnement = ref.read(sourceNotesProvider).gestes.listen(_recevoir);
    ref.onDispose(abonnement.cancel);
    return const RetardInconnu();
  }

  void mesurer() => state = const RetardAttendu();

  void _recevoir(Geste geste) {
    if (state is! RetardAttendu || geste is! NoteJouee || !geste.enfoncee) return;
    final chemin = ref.read(horlogeProvider).maintenant - geste.heure;
    state = RetardMesure(chemin + ref.read(sortieSonProvider).tampon);
  }
}
