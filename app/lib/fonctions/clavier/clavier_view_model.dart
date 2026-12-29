import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../reglages/reglages_view_model.dart';
import '../services.dart';

/// Les claviers MIDI de l'ordinateur, et celui que Tok écoute.
class EtatClaviers {
  const EtatClaviers({this.actif, this.claviers = const []});
  final ClavierMidi? actif;
  final List<ClavierMidi> claviers;
}

final claviersProvider = NotifierProvider<ClavierViewModel, EtatClaviers>(ClavierViewModel.new);

class ClavierViewModel extends Notifier<EtatClaviers> {
  @override
  EtatClaviers build() {
    final abonnement = _prise.evenements.listen((_) => state = _lire());
    ref.onDispose(abonnement.cancel);
    return _lire();
  }

  PriseMidi get _prise => ref.read(priseMidiProvider);
  EtatClaviers _lire() => EtatClaviers(actif: _prise.actif, claviers: _prise.claviers);

  /// Passe au clavier suivant et le retient.
  Future<void> changer() async {
    final claviers = _prise.claviers;
    if (claviers.isEmpty) return;
    final rang = claviers.indexWhere((c) => c == _prise.actif);
    final suivant = claviers[(rang + 1) % claviers.length];
    await _prise.choisir(suivant);
    ref.read(reglagesProvider.notifier).changer((r) => r.copie(clavier: suivant.id));
    state = _lire();
  }
}
