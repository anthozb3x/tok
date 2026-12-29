import 'package:meta/meta.dart';

import '../partition/morceau.dart';
import '../partition/valeurs.dart';

/// L'heure, donnée de l'extérieur : le moteur ne lit jamais celle du système.
abstract interface class Horloge {
  Duration get maintenant;
}

enum Mode { ecouter, apprendre, prise }

/// Les mains que l'utilisateur travaille. Tok joue l'autre.
enum MainsJouees {
  droite('Main droite'),
  gauche('Main gauche'),
  lesDeux('Les deux mains');

  const MainsJouees(this.texte);
  final String texte;

  /// La main droite d'abord, si elle joue.
  static MainsJouees pourCommencer(Set<Main> mains) =>
      mains.contains(Main.droite) ? droite : gauche;

  bool comprend(Main main) => this == lesDeux || name == main.name;

  MainsJouees get suivante => values[(index + 1) % values.length];
}

/// Le tempo, en pour cent de celui du morceau : de 40 à 120, par pas de 10.
extension type const Vitesse._(int pourcent) {
  factory Vitesse(int pourcent) {
    if (pourcent < min || pourcent > max || pourcent % pas != 0) {
      throw ArgumentError.value(pourcent, 'vitesse');
    }
    return Vitesse._(pourcent);
  }

  static const min = 40;
  static const max = 120;
  static const pas = 10;
  static const depart = Vitesse._(70);

  /// Après la plus rapide, on revient à la plus lente.
  Vitesse get suivante => Vitesse._(pourcent >= max ? min : pourcent + pas);

  Tempo de(Tempo tempo) => tempo.fois(pourcent / 100);
}

/// La force d'une touche, de 0 à 1.
extension type const Force._(double valeur) {
  factory Force(double valeur) => Force._(valeur.isNaN ? 0 : valeur.clamp(0, 1).toDouble());

  static const moyenne = Force._(0.6);
  static const douce = Force._(0.45);
}

/// En pour cent.
extension type const Score._(int valeur) {
  factory Score(int valeur) => valeur < 0 || valeur > 100
      ? throw RangeError.range(valeur, 0, 100, 'score')
      : Score._(valeur);

  /// Apprendre : chaque erreur pèse autant qu'une note.
  factory Score.apprendre({required int notes, required int erreurs}) =>
      Score((100 * notes / (notes + erreurs)).round());

  /// Prise : une erreur coûte une demi-note.
  factory Score.prise({required int justes, required int erreurs, required int notes}) {
    final brut = (100 * (justes - 0.5 * erreurs) / notes).round();
    return Score(brut < 0 ? 0 : brut);
  }

  static const pourGraver = 80;

  bool get grave => valeur >= pourGraver;

  /// Le nombre de notes justes qu'il fallait pour graver.
  static int justesPourGraver({required int erreurs, required int notes}) {
    var justes = 0;
    while (justes < notes && !Score.prise(justes: justes, erreurs: erreurs, notes: notes).grave) {
      justes++;
    }
    return justes;
  }
}

/// Les notes à jouer en même temps.
@immutable
class Pas {
  const Pas(this.notes);

  /// En noires : en dessous, deux notes commencent ensemble.
  static const ecart = 0.02;

  final List<Note> notes;

  Beat get debut => notes.first.debut;

  /// [notes] est dans l'ordre du temps. Les petites notes ne sont jamais exigées.
  static List<Pas> grouper(Iterable<Note> notes) {
    final groupes = <List<Note>>[];
    for (final n in notes.where((n) => !n.petite)) {
      final avec = groupes.lastOrNull;
      if (avec != null && n.debut.valeur - avec.first.debut.valeur < ecart) {
        avec.add(n);
      } else {
        groupes.add([n]);
      }
    }
    return [for (final g in groupes) Pas(List.unmodifiable(g))];
  }
}
