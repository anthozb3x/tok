import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../fonctions/accueil/accueil_view_model.dart';
import '../fonctions/clavier/clavier_view_model.dart';
import '../fonctions/navigation/navigation_view_model.dart';
import '../fonctions/reglages/reglages_view_model.dart';
import '../fonctions/services.dart';

/// La souris sur le clavier dessiné.
typedef SourisSurLeClavier = ({ValueChanged<int> enfoncer, ValueChanged<int> relacher});

final sourisProvider = Provider<SourisSurLeClavier>(
  (_) => throw UnimplementedError('souris non fournie'),
);

/// Relie le clavier du joueur et la navigation à tous les écrans.
class AmbianceDuJoueur extends ConsumerStatefulWidget {
  const AmbianceDuJoueur({super.key, required this.enfant});

  final Widget enfant;

  @override
  ConsumerState<AmbianceDuJoueur> createState() => _AmbianceDuJoueurState();
}

class _AmbianceDuJoueurState extends ConsumerState<AmbianceDuJoueur> {
  final _enfoncees = ValueNotifier<Set<int>>(const {});
  final _appuis = StreamController<int>.broadcast(sync: true);
  late final StreamSubscription<Geste> _gestes;

  @override
  void initState() {
    super.initState();
    _gestes = ref.read(sourceNotesProvider).gestes.listen(_recevoir);
  }

  @override
  void dispose() {
    unawaited(_gestes.cancel());
    unawaited(_appuis.close());
    _enfoncees.dispose();
    super.dispose();
  }

  void _recevoir(Geste geste) {
    if (geste is! NoteJouee) return;
    final midi = geste.hauteur.midi;
    _enfoncees.value = geste.enfoncee
        ? {..._enfoncees.value, midi}
        : ({..._enfoncees.value}..remove(midi));
    if (geste.enfoncee) _appuis.add(midi);
  }

  @override
  Widget build(BuildContext context) {
    final reglages = ref.watch(reglagesProvider);
    final clavier = ref.watch(claviersProvider).actif;
    final souris = ref.watch(sourisProvider);
    final navigation = ref.read(navigationProvider.notifier);
    return Ambiance(
      etatClavier: clavier == null ? EtatClavier.aucun : EtatClavier.connecte,
      plage: PlageDeTouches.entre(reglages.etendue.grave.midi, reglages.etendue.aigue.midi),
      enfoncees: _enfoncees,
      appuis: _appuis.stream,
      onAppui: souris.enfoncer,
      onRelache: souris.relacher,
      onAller: (onglet) => navigation.ouvrirOnglet(onglet.name),
      onClavier: () => ref.read(accueilProvider.notifier).refaire(Etape.brancher),
      child: widget.enfant,
    );
  }
}
