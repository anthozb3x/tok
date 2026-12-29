import 'package:tok_domaine/tok_domaine.dart';

import 'fichier_json.dart';

/// Les réglages dans `reglages.json`. Une valeur illisible reprend celle de départ.
class DepotReglagesFichier implements DepotReglages {
  DepotReglagesFichier(String chemin) : _fichier = FichierJson(chemin);

  final FichierJson _fichier;

  @override
  Future<Reglages> lire() async {
    final Object? lu;
    try {
      lu = await _fichier.lire();
    } on FormatException {
      await _fichier.mettreDeCote();
      return const Reglages();
    }
    if (lu is! Map<String, dynamic>) return const Reglages();
    final champs = lu;
    T? valeur<T>(String cle) => switch (champs[cle]) {
      final T v => v,
      _ => null,
    };
    const defaut = Reglages();
    return Reglages(
      clavier: valeur('clavier'),
      etendue: _etendue(valeur('grave'), valeur('aigue')),
      clavierDuPc: valeur('clavierDuPc') ?? defaut.clavierDuPc,
      sonDeTok: valeur('sonDeTok') ?? defaut.sonDeTok,
      volume: (valeur<num>('volume') ?? defaut.volume).clamp(0, 1).toDouble(),
      metronome: valeur('metronome') ?? defaut.metronome,
      sortie: valeur('sortie'),
      noms: NomDesNotes.values.asNameMap()[champs['noms']] ?? defaut.noms,
      tempoDeDepart: _vitesse(valeur('tempoDeDepart')),
      decompte: valeur('decompte') ?? defaut.decompte,
      attendre: valeur('attendre') ?? defaut.attendre,
      chercherMisesAJour: valeur('chercherMisesAJour') ?? defaut.chercherMisesAJour,
      priseAuTempo: valeur('priseAuTempo') ?? defaut.priseAuTempo,
      moinsDAnimations: valeur('moinsDAnimations'),
      accueilVu: valeur('accueilVu') ?? defaut.accueilVu,
    );
  }

  EtendueClavier _etendue(int? grave, int? aigue) {
    if (grave == null || aigue == null) return EtendueClavier.complete;
    try {
      return EtendueClavier(Hauteur(grave), Hauteur(aigue));
      // Une étendue impossible dans le fichier reprend celle de départ.
      // ignore: avoid_catching_errors
    } on ArgumentError {
      return EtendueClavier.complete;
    }
  }

  Vitesse _vitesse(int? pourcent) =>
      pourcent == null ||
          pourcent < Vitesse.min ||
          pourcent > Vitesse.max ||
          pourcent % Vitesse.pas != 0
      ? Vitesse.depart
      : Vitesse(pourcent);

  @override
  Future<void> garder(Reglages r) => _fichier.ecrire({
    'version': 1,
    'clavier': r.clavier,
    'grave': r.etendue.grave.midi,
    'aigue': r.etendue.aigue.midi,
    'clavierDuPc': r.clavierDuPc,
    'sonDeTok': r.sonDeTok,
    'volume': r.volume,
    'metronome': r.metronome,
    'sortie': r.sortie,
    'noms': r.noms.name,
    'tempoDeDepart': r.tempoDeDepart.pourcent,
    'decompte': r.decompte,
    'attendre': r.attendre,
    'chercherMisesAJour': r.chercherMisesAJour,
    'priseAuTempo': r.priseAuTempo,
    'moinsDAnimations': r.moinsDAnimations,
    'accueilVu': r.accueilVu,
  });
}
