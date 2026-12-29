import 'package:tok_domaine/tok_domaine.dart';

/// Prépare une séance avec les réglages de l'utilisateur.
class PreparerSeance {
  const PreparerSeance(this._horloge);
  final Horloge _horloge;

  /// Lève [SeanceImpossible] si la main choisie n'a rien à jouer.
  Seance call(
    Morceau morceau, {
    required Passage passage,
    required Mode mode,
    required MainsJouees mains,
    required Vitesse vitesse,
    required Reglages reglages,
    int? mesure,
  }) => Seance(
    morceau,
    Demande(
      passage: passage,
      mode: mode,
      mains: mains,
      vitesse: vitesse,
      mesure: mesure,
      decompte: reglages.decompte,
      attendre: reglages.attendre,
    ),
    _horloge,
  );
}

/// Fait entendre ce qui se passe dans une séance.
class FaireSonner {
  const FaireSonner(this._instrument);
  final Instrument _instrument;

  /// [intensites] rejoue une prise avec sa force, note par note.
  void call(
    List<EvenementJeu> evenements, {
    required bool metronome,
    Map<IdNote, Force> intensites = const {},
  }) {
    for (final e in evenements) {
      switch (e) {
        case TokJoue(:final note):
          _instrument.tokJoue(note.hauteur, intensites[note.id] ?? Force.douce);
        case TokRelache(:final note):
          _instrument.tokRelache(note.hauteur);
        case Battement(:final premier, :final decompte) when metronome || decompte != null:
          _instrument.battre(premier: premier);
        case _:
      }
    }
  }
}

/// Fait sonner ce que l'utilisateur joue, d'où que ça vienne. Le son part avant tout le reste.
class EcouterLeJoueur {
  EcouterLeJoueur(SourceNotes source, Instrument instrument) {
    source.gestes.listen((geste) {
      switch (geste) {
        case NoteJouee(:final hauteur, :final force, enfoncee: true):
          instrument.enfoncer(hauteur, force);
        case NoteJouee(:final hauteur):
          instrument.relacher(hauteur);
        case PedaleJouee(:final enfoncee):
          instrument.pedale(enfoncee: enfoncee);
      }
    });
  }
}
