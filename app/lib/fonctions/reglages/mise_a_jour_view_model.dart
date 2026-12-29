import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../services.dart';
import 'reglages_view_model.dart';

@immutable
class EtatMiseAJour {
  const EtatMiseAJour({this.nouvelle, this.avancee, this.message});

  final NouvelleVersion? nouvelle;

  /// De 0 à 1 pendant le téléchargement, sinon `null`.
  final double? avancee;

  /// Ce qui a raté, à dire à l'utilisateur.
  final String? message;
}

final miseAJourVmProvider = NotifierProvider<MiseAJourViewModel, EtatMiseAJour>(
  MiseAJourViewModel.new,
);

/// Cherche une nouvelle version au lancement. Ne télécharge que si on le demande.
class MiseAJourViewModel extends Notifier<EtatMiseAJour> {
  Telechargement? _telechargement;

  @override
  EtatMiseAJour build() {
    // Couper le réglage oublie l'avis, le rallumer cherche tout de suite.
    final permis = ref.watch(reglagesProvider.select((r) => r.chercherMisesAJour));
    ref.onDispose(() {
      annuler();
      _telechargement = null;
    });
    if (permis) unawaited(_chercher());
    return const EtatMiseAJour();
  }

  bool get possible => _service != null;
  MiseAJour? get _service => ref.read(miseAJourProvider);

  Future<void> _chercher() async {
    final nouvelle = await _service?.chercher();
    if (!ref.mounted || nouvelle == null) return;
    if (ref.read(reglagesProvider).chercherMisesAJour) state = EtatMiseAJour(nouvelle: nouvelle);
  }

  Future<void> mettreAJour() async {
    final nouvelle = state.nouvelle;
    final service = _service;
    if (nouvelle == null || service == null || _telechargement != null) return;
    final t = _telechargement = service.telecharger(nouvelle);
    state = EtatMiseAJour(nouvelle: nouvelle, avancee: 0);
    final suivi = t.avancee.listen((a) {
      if (_telechargement != null) state = EtatMiseAJour(nouvelle: nouvelle, avancee: a);
    });
    final echec = await t.fin;
    unawaited(suivi.cancel());
    // Le réglage a pu être coupé entre-temps.
    if (!identical(_telechargement, t)) return;
    _telechargement = null;
    if (echec != null) {
      state = EtatMiseAJour(
        nouvelle: nouvelle,
        message: echec == EchecTelechargement.annule ? null : echec.message,
      );
      return;
    }
    if (await service.installer(nouvelle) || !ref.mounted) return;
    state = EtatMiseAJour(
      nouvelle: nouvelle,
      message: 'Windows a bloqué l’installation. Recommence, ou passe par la page du projet.',
    );
  }

  void annuler() => _telechargement?.annuler();
}
