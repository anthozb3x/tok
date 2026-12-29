import 'package:tok_domaine/tok_domaine.dart';

/// Écrit une correction, ou revient dessus. Les prises des autres passages restent.
class CorrigerMesure {
  const CorrigerMesure(this._morceaux, this._progression);
  final DepotMorceaux _morceaux;
  final DepotProgression _progression;

  Future<EchecImport?> call(MorceauOuvert ouvert, Brouillon brouillon) async {
    final echec = await _morceaux.corriger(
      ouvert.id,
      mesure: brouillon.mesure,
      gestes: brouillon.gestes,
    );
    if (echec == null) await _effacerLaPrise(ouvert, brouillon.mesure);
    return echec;
  }

  /// La prise du passage corrigé ne correspond plus à ses notes.
  Future<void> _effacerLaPrise(MorceauOuvert ouvert, int mesure) async {
    final passages = ouvert.morceau.passages;
    final passage = passages.firstWhere((p) => mesure >= p.premiere && mesure <= p.derniere);
    final disque = await _progression.lire(ouvert.id, passages: passages.length);
    if (disque.prise(passage.numero) == null) return;
    await _progression.garder(
      ouvert.id,
      disque.avecPassages(passages.length, effaces: {passage.numero}),
    );
  }

  Future<EchecImport?> annuler(MorceauOuvert ouvert) => _morceaux.annulerCorrection(ouvert.id);
}
