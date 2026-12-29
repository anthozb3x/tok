import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Geste;

import '../morceau/morceau_view_model.dart';
import '../navigation/navigation_view_model.dart';
import '../services.dart';
import 'repertoire_etat.dart';

final repertoireProvider = NotifierProvider<RepertoireViewModel, EtatRepertoire>(
  RepertoireViewModel.new,
);

class RepertoireViewModel extends Notifier<EtatRepertoire> {
  @override
  EtatRepertoire build() {
    Future.microtask(actualiser);
    return const EtatRepertoire();
  }

  /// Relit le dossier. Le morceau choisi le reste, ou [choisir] le devient.
  Future<void> actualiser({IdMorceau? choisir}) async {
    final voulu = choisir ?? state.actuel?.fiche.id;
    final morceaux = await ref.read(listerRepertoireProvider)();
    if (!ref.mounted) return;
    final rang = morceaux.indexWhere((m) => m.fiche.id == voulu);
    state = EtatRepertoire(
      morceaux: morceaux,
      abime: ref.read(depotProgressionProvider).abimes.isNotEmpty,
      choisi: rang >= 0 ? rang : state.choisi.clamp(0, morceaux.isEmpty ? 0 : morceaux.length - 1),
    );
  }

  void suivant() => _avancer(1);
  void precedent() => _avancer(-1);

  void _avancer(int pas) {
    final nombre = state.morceaux?.length ?? 0;
    if (nombre > 0) state = state.copie(choisi: (state.choisi + pas) % nombre);
  }

  /// Toucher une pochette la choisit. La toucher encore l'ouvre.
  void toucher(int rang) {
    if (rang == state.choisi) {
      ouvrir();
    } else {
      state = state.copie(choisi: rang);
    }
  }

  Future<void> ouvrir({int? passage}) async {
    final id = state.actuel?.fiche.id;
    if (id != null) await ouvrirCelui(id, passage: passage);
  }

  Future<void> ouvrirCelui(IdMorceau id, {int? passage}) async {
    await ref.read(morceauProvider.notifier).ouvrir(id, passage: passage);
    ref.read(navigationProvider.notifier).aller(const LieuMorceau());
  }

  Future<void> essayerLOde() async {
    await ref.read(depotMorceauxProvider).installerExemples(encore: true);
    await actualiser();
    await ouvrir();
  }

  // Renommer et supprimer.

  void renommer() {
    final fiche = state.actuel?.fiche;
    if (fiche == null) return;
    state = state.copie(geste: Geste.renommer, titre: fiche.titre, compositeur: fiche.compositeur);
  }

  void ecrireTitre(String titre) => state = state.copie(titre: titre);
  void ecrireCompositeur(String nom) => state = state.copie(compositeur: nom);
  void demanderASupprimer() => state = state.copie(geste: Geste.supprimer);
  void annuler() => state = state.copie(geste: Geste.feuilleter);

  Future<void> garderLeNom() async {
    final fiche = state.actuel?.fiche;
    if (fiche == null) return;
    final titre = state.titre.trim();
    await ref
        .read(depotMorceauxProvider)
        .renommer(
          fiche.id,
          titre: titre.isEmpty ? fiche.titre : titre,
          compositeur: state.compositeur.trim(),
        );
    await actualiser();
  }

  Future<void> supprimer() async {
    final id = state.actuel?.fiche.id;
    if (id == null) return;
    ref.read(morceauProvider.notifier).oublier(id);
    await ref.read(supprimerMorceauProvider)(id);
    await actualiser();
  }
}
