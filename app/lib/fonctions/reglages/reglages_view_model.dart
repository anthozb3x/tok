import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../services.dart';

final reglagesProvider = NotifierProvider<ReglagesViewModel, Reglages>(ReglagesViewModel.new);

/// Un changement s'applique tout de suite, puis se garde.
class ReglagesViewModel extends Notifier<Reglages> {
  @override
  Reglages build() => ref.watch(reglagesDeDepartProvider);

  void changer(Reglages Function(Reglages) modifier) {
    final avant = state;
    state = modifier(avant);
    ref.read(appliquerReglagesProvider)(avant, state);
    unawaited(ref.read(depotReglagesProvider).garder(state));
  }
}
