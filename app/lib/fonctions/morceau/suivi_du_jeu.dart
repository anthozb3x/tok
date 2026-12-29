import 'package:tok_domaine/tok_domaine.dart';

import 'morceau_etat.dart';

/// Traduit les événements du moteur en ce que l'écran de jeu montre.
class SuiviDuJeu {
  SuiviDuJeu(Morceau morceau, this._demande)
    : _pas = Pas.grouper(
        morceau
            .notesDe(_demande.passage)
            .where(
              (n) =>
                  _demande.mains.comprend(n.main) &&
                  (_demande.mesure == null || n.mesure == _demande.mesure),
            ),
      );

  /// Combien de temps une fausse note reste rayée.
  static const rayure = Duration(milliseconds: 900);

  final Demande _demande;
  final List<Pas> _pas;
  Duration _finRayure = Duration.zero;

  bool get _ecoute => _demande.mode == Mode.ecouter;

  EnJeu get depart => EnJeu(
    mode: _demande.mode,
    courantes: _ecoute ? const [] : _pas.firstOrNull?.notes ?? const [],
  );

  EnJeu suivre(EnJeu jeu, List<EvenementJeu> evenements, Duration maintenant) {
    final jouees = {...jeu.jouees};
    final ratees = {...jeu.ratees};
    final tok = {...jeu.tok};
    var fausses = jeu.fausses;
    var indice = jeu.indice;
    var decompte = jeu.decompte;
    var courantes = jeu.courantes;
    for (final e in evenements) {
      switch (e) {
        case TokJoue(:final note):
          tok.add(note.hauteur);
          if (_ecoute) courantes = _ajouter(courantes, note, jouees);
        case TokRelache(:final note):
          tok.remove(note.hauteur);
          if (_ecoute) jouees.add(note.id);
        case Battement():
          decompte = e.decompte;
        case NoteJuste(:final note):
          jouees.add(note.id);
          fausses = const {};
          indice = null;
        case NoteRatee(:final note):
          ratees.add(note.id);
        case NoteFausse():
          fausses = {e.hauteur};
          indice = e.attendues;
          _finRayure = maintenant + rayure;
        case PasReussi() || SeanceFinie() || PassageGrave():
      }
    }
    return EnJeu(
      mode: jeu.mode,
      jouees: jouees,
      ratees: ratees,
      courantes: _ecoute ? courantes : _aJouer(jouees, ratees),
      fausses: fausses,
      tok: tok,
      indice: indice,
      decompte: decompte,
      fini: evenements.any((e) => e is SeanceFinie),
    );
  }

  /// En écoute, la surbrillance suit la main choisie. Un accord avance d'un bloc.
  List<Note> _ajouter(List<Note> courantes, Note note, Set<IdNote> jouees) {
    if (!_demande.mains.comprend(note.main) || note.petite) return courantes;
    final ensemble =
        courantes.isNotEmpty && note.debut.valeur - courantes.first.debut.valeur < Pas.ecart;
    if (ensemble) return [...courantes, note];
    jouees.addAll(courantes.map((n) => n.id));
    return [note];
  }

  List<Note> _aJouer(Set<IdNote> jouees, Set<IdNote> ratees) {
    for (final pas in _pas) {
      final reste = [
        for (final n in pas.notes)
          if (!jouees.contains(n.id) && !ratees.contains(n.id)) n,
      ];
      if (reste.isNotEmpty) return reste;
    }
    return const [];
  }

  /// Efface la rayure d'une fausse note quand son temps est passé.
  EnJeu apaiser(EnJeu jeu, Duration maintenant) => jeu.fausses.isEmpty || maintenant < _finRayure
      ? jeu
      : jeu.copie(fausses: const {}, indice: () => null);
}
