import 'package:meta/meta.dart';

import '../partition/morceau.dart';
import '../partition/valeurs.dart';
import 'valeurs_jeu.dart';

/// Ce qui se passe pendant une séance.
@immutable
sealed class EvenementJeu {
  const EvenementJeu();
}

/// Tok joue une note : l'autre main, ou tout le passage en écoute.
final class TokJoue extends EvenementJeu {
  const TokJoue(this.note);
  final Note note;
}

final class TokRelache extends EvenementJeu {
  const TokRelache(this.note);
  final Note note;
}

/// Un temps passe. [decompte] vaut 1, 2, 3… avant le départ, puis `null`.
final class Battement extends EvenementJeu {
  const Battement({required this.premier, this.decompte});
  final bool premier;
  final int? decompte;
}

final class NoteJuste extends EvenementJeu {
  const NoteJuste(this.note);
  final Note note;
}

/// Toutes les notes d'un pas sont jouées.
final class PasReussi extends EvenementJeu {
  const PasReussi(this.pas);
  final Pas pas;
}

/// Une touche de trop, et les notes qu'il fallait chercher.
final class NoteFausse extends EvenementJeu {
  const NoteFausse(this.hauteur, this.attendues);
  final Hauteur hauteur;
  final List<Hauteur> attendues;
}

final class NoteRatee extends EvenementJeu {
  const NoteRatee(this.note);
  final Note note;
}

final class SeanceFinie extends EvenementJeu {
  const SeanceFinie(this.resultat);

  /// `null` en écoute.
  final Resultat? resultat;
}

final class PassageGrave extends EvenementJeu {
  const PassageGrave(this.prise);
  final Prise prise;
}

/// Le bilan d'une séance.
@immutable
class Resultat {
  const Resultat({
    required this.score,
    required this.notes,
    required this.ratees,
    required this.erreurs,
  });

  final Score score;

  /// Toutes les notes demandées.
  final List<Note> notes;
  final List<Note> ratees;
  final int erreurs;

  int get justes => notes.length - ratees.length;
  int get justesPourGraver => Score.justesPourGraver(erreurs: erreurs, notes: notes.length);

  /// La mesure où il manque le plus de notes, la première en cas d'égalité.
  int? get mesureQuiCoince {
    final parMesure = <int, int>{};
    for (final n in ratees) {
      parMesure.update(n.mesure, (v) => v + 1, ifAbsent: () => 1);
    }
    if (parMesure.isEmpty) return null;
    return parMesure.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }
}

/// Une prise réussie, gravée sur le disque.
@immutable
class Prise {
  const Prise({
    required this.passage,
    required this.score,
    required this.mains,
    required this.vitesse,
    required this.intensites,
  });

  /// Le numéro du passage.
  final int passage;
  final Score score;
  final MainsJouees mains;
  final Vitesse vitesse;

  /// La force de chaque note demandée, 0 si elle est ratée. C'est le sillon.
  final List<Force> intensites;
}
