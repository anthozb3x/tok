import 'package:meta/meta.dart';
import 'package:tok_application/tok_application.dart';
import 'package:tok_domaine/tok_domaine.dart';

sealed class EtatMorceau {
  const EtatMorceau();
}

final class AucunMorceau extends EtatMorceau {
  const AucunMorceau({this.introuvable = false});
  final bool introuvable;
}

/// Un morceau est ouvert : [phase] dit ce qu'on y fait.
@immutable
final class MorceauPose extends EtatMorceau {
  const MorceauPose({
    required this.pupitre,
    required this.numero,
    required this.mains,
    required this.vitesse,
    this.phase = const AuLivre(),
    this.message,
  });

  final Pupitre pupitre;

  /// Le numéro du passage ouvert.
  final int numero;
  final MainsJouees mains;
  final Vitesse vitesse;
  final Phase phase;

  /// Pourquoi la dernière demande n'a pas marché.
  final String? message;

  Morceau get morceau => pupitre.morceau;
  Passage get passage => morceau.passages[numero - 1];

  /// La mesure à vérifier avant de pouvoir graver ce passage.
  Doute? get doute => pupitre.ouvert.relecture.retient(passage);

  MorceauPose copie({
    Pupitre? pupitre,
    int? numero,
    MainsJouees? mains,
    Vitesse? vitesse,
    Phase? phase,
    String? message,
  }) => MorceauPose(
    pupitre: pupitre ?? this.pupitre,
    numero: numero ?? this.numero,
    mains: mains ?? this.mains,
    vitesse: vitesse ?? this.vitesse,
    phase: phase ?? this.phase,
    message: message,
  );
}

sealed class Phase {
  const Phase();

  /// Ce qu'on joue, ou qu'on vient de jouer.
  Mode? get mode => null;
}

final class AuLivre extends Phase {
  const AuLivre();
}

/// Écouter, apprendre et prise : seul le mode change.
@immutable
final class EnJeu extends Phase {
  const EnJeu({
    required this.mode,
    this.jouees = const {},
    this.ratees = const {},
    this.courantes = const [],
    this.fausses = const {},
    this.tok = const {},
    this.indice,
    this.decompte,
    this.fini = false,
  });

  @override
  final Mode mode;
  final Set<IdNote> jouees;
  final Set<IdNote> ratees;

  /// Les notes à jouer maintenant, ou celles qu'on entend en écoute.
  final List<Note> courantes;

  /// Les touches rayées : l'utilisateur vient de se tromper.
  final Set<Hauteur> fausses;

  /// Les touches que Tok enfonce.
  final Set<Hauteur> tok;

  /// Les notes à chercher après une erreur.
  final List<Hauteur>? indice;
  final int? decompte;

  /// Une écoute terminée reste à l'écran.
  final bool fini;

  EnJeu copie({
    Set<IdNote>? jouees,
    Set<IdNote>? ratees,
    List<Note>? courantes,
    Set<Hauteur>? fausses,
    Set<Hauteur>? tok,
    List<Hauteur>? Function()? indice,
    int? Function()? decompte,
    bool? fini,
  }) => EnJeu(
    mode: mode,
    jouees: jouees ?? this.jouees,
    ratees: ratees ?? this.ratees,
    courantes: courantes ?? this.courantes,
    fausses: fausses ?? this.fausses,
    tok: tok ?? this.tok,
    indice: indice == null ? this.indice : indice(),
    decompte: decompte == null ? this.decompte : decompte(),
    fini: fini ?? this.fini,
  );
}

final class EnPause extends Phase {
  const EnPause({required this.jeu, required this.mesure, this.debranche = false});

  /// Ce qu'on retrouvera en reprenant.
  final EnJeu jeu;
  final int mesure;

  /// Le clavier est parti pendant le jeu.
  final bool debranche;

  @override
  Mode get mode => jeu.mode;

  EnPause get rebranche => EnPause(jeu: jeu, mesure: mesure);
}

/// La fin d'un « apprendre », ou d'une prise qui n'a pas suffi.
final class AuBilan extends Phase {
  const AuBilan({required this.mode, required this.resultat});
  @override
  final Mode mode;
  final Resultat resultat;
}

final class PriseGravee extends Phase {
  const PriseGravee({required this.prise, this.meilleure});
  final Prise prise;

  /// L'ancienne prise, gardée parce qu'elle était meilleure.
  final Prise? meilleure;
}

final class ToutEstGrave extends Phase {
  const ToutEstGrave();
}
