import 'package:meta/meta.dart';

import '../partition/morceau.dart';
import '../partition/valeurs.dart';

enum GenreDeDoute { rythme, alteration, signale }

enum StatutDeDoute { aVerifier, validee, corrigee }

/// Une mesure dont Tok, ou l'utilisateur, n'est pas sûr.
@immutable
class Doute {
  const Doute({
    required this.genre,
    required this.mesure,
    required this.main,
    this.statut = StatutDeDoute.aVerifier,
    this.trouve,
    this.attendu,
    this.note,
  });

  final GenreDeDoute genre;
  final int mesure;
  final Main main;
  final StatutDeDoute statut;

  /// Pour un doute de rythme, la durée lue et celle du chiffrage.
  final Beat? trouve;
  final Beat? attendu;

  /// La note en cause, si on la connaît.
  final IdNote? note;

  bool get aVerifier => statut == StatutDeDoute.aVerifier;

  Doute avec(StatutDeDoute statut) => Doute(
    genre: genre,
    mesure: mesure,
    main: main,
    statut: statut,
    trouve: trouve,
    attendu: attendu,
    note: note,
  );
}

/// Les doutes d'un morceau. Un passage qui en contient un à vérifier se joue, mais ne se grave pas.
@immutable
class Relecture {
  const Relecture([this.doutes = const [], this.pages = const []]);

  /// La première mesure de chaque photo, pour un morceau lu sur papier.
  final List<int> pages;

  /// Le rang de la photo où se trouve [mesure].
  int pageDe(int mesure) {
    final rang = pages.lastIndexWhere((debut) => debut <= mesure);
    return rang < 0 ? 0 : rang;
  }

  final List<Doute> doutes;

  List<Doute> get aVerifier => [
    for (final d in doutes)
      if (d.aVerifier) d,
  ];

  /// Le premier doute qui empêche de graver [passage].
  Doute? retient(Passage passage) => aVerifier
      .where((d) => d.mesure >= passage.premiere && d.mesure <= passage.derniere)
      .firstOrNull;

  /// « C'est bon comme ça. »
  Relecture valider(Doute doute) => Relecture([
    for (final d in doutes) identical(d, doute) ? d.avec(StatutDeDoute.validee) : d,
  ], pages);

  /// « Cette note est fausse. » Signaler deux fois la même mesure ne fait qu'un doute.
  Relecture signaler(int mesure, Main main) =>
      doutes.any(
        (d) =>
            d.aVerifier && d.genre == GenreDeDoute.signale && d.mesure == mesure && d.main == main,
      )
      ? this
      : Relecture(
          [...doutes, Doute(genre: GenreDeDoute.signale, mesure: mesure, main: main)]
            ..sort((a, b) => a.mesure - b.mesure),
          pages,
        );
}

/// Un geste sur la partition. L'atelier les applique dans l'ordre.
@immutable
sealed class Correction {
  const Correction(this.id);
  final IdNote id;
}

/// Une autre hauteur, une autre durée, ou les deux.
final class ChangerNote extends Correction {
  const ChangerNote(super.id, {this.hauteur, this.duree});
  final Hauteur? hauteur;
  final Beat? duree;
}

final class MettreUnSilence extends Correction {
  const MettreUnSilence(super.id);
}

final class SupprimerNote extends Correction {
  const SupprimerNote(super.id);
}

/// [id] est celui de la nouvelle note.
final class AjouterNote extends Correction {
  const AjouterNote(super.id, {required this.apres, required this.hauteur, required this.duree});
  final IdNote apres;
  final Hauteur hauteur;
  final Beat duree;
}
