import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../clavier/geometrie_clavier.dart';

enum Onglet { morceau, repertoire, progres, reglages }

enum EtatClavier {
  connecte('Clavier connecté'),
  trouve('Clavier trouvé'),
  aucun('Aucun clavier');

  const EtatClavier(this.texte);
  final String texte;
}

/// Ce que tous les écrans partagent : le clavier du joueur et la navigation.
/// L'app le fournit une fois, `EcranTok` et `EnteteTok` s'en servent.
class Ambiance extends InheritedWidget {
  const Ambiance({
    super.key,
    this.etatClavier = EtatClavier.aucun,
    this.plage = PlageDeTouches.complete,
    this.enfoncees = const _Personne(),
    this.appuis = const Stream.empty(),
    this.onAppui,
    this.onRelache,
    this.onAller,
    this.onClavier,
    required super.child,
  });

  final EtatClavier etatClavier;

  /// Les touches du vrai clavier.
  final PlageDeTouches plage;
  final ValueListenable<Set<int>> enfoncees;

  /// Chaque touche jouée, d'où qu'elle vienne.
  final Stream<int> appuis;
  final ValueChanged<int>? onAppui;
  final ValueChanged<int>? onRelache;
  final ValueChanged<Onglet>? onAller;
  final VoidCallback? onClavier;

  static const _parDefaut = Ambiance(child: SizedBox());

  static Ambiance de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Ambiance>() ?? _parDefaut;

  @override
  bool updateShouldNotify(Ambiance ancien) =>
      ancien.etatClavier != etatClavier ||
      ancien.plage != plage ||
      ancien.enfoncees != enfoncees ||
      ancien.appuis != appuis;
}

class _Personne implements ValueListenable<Set<int>> {
  const _Personne();
  @override
  Set<int> get value => const {};
  @override
  void addListener(VoidCallback _) {}
  @override
  void removeListener(VoidCallback _) {}
}
