import 'package:meta/meta.dart';
import 'package:tok_domaine/tok_domaine.dart';

@immutable
sealed class EtatControle {
  const EtatControle();
}

final class ControleFerme extends EtatControle {
  const ControleFerme();
}

/// On regarde une mesure : on l'écoute, on la valide ou on la corrige.
final class Verification extends EtatControle {
  const Verification({
    required this.ouvert,
    required this.doute,
    required this.rang,
    required this.total,
    this.brouillon,
    this.occupe = false,
    this.message,
    this.tok = const {},
  });

  final MorceauOuvert ouvert;
  final Doute doute;

  /// « Doute 1 sur 3 ».
  final int rang;
  final int total;

  /// La correction en cours, ou `null` tant qu'on vérifie.
  final Brouillon? brouillon;

  /// L'atelier est en train d'écrire.
  final bool occupe;
  final String? message;

  /// Les touches que Tok joue pendant l'écoute.
  final Set<Hauteur> tok;

  Passage get passage => ouvert.morceau.passages.firstWhere(
    (p) => doute.mesure >= p.premiere && doute.mesure <= p.derniere,
  );
  Mesure get mesure => ouvert.morceau.mesures[doute.mesure - 1];

  Verification copie({
    Brouillon? Function()? brouillon,
    bool? occupe,
    String? message,
    Set<Hauteur>? tok,
  }) => Verification(
    ouvert: ouvert,
    doute: doute,
    rang: rang,
    total: total,
    brouillon: brouillon == null ? this.brouillon : brouillon(),
    occupe: occupe ?? this.occupe,
    message: message,
    tok: tok ?? this.tok,
  );
}

/// Tok joue tout le morceau, et montre la photo de la page en cours.
final class SuiviDeLaPhoto extends EtatControle {
  const SuiviDeLaPhoto(this.ouvert, {required this.mesure, this.tok = const {}});
  final MorceauOuvert ouvert;
  final int mesure;
  final Set<Hauteur> tok;

  int get page => ouvert.relecture.pageDe(mesure);
}

/// Plus aucun doute à vérifier.
final class ControleFini extends EtatControle {
  const ControleFini(this.ouvert, {this.message});
  final MorceauOuvert ouvert;
  final String? message;
}
