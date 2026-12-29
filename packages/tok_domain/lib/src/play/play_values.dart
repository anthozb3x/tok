import 'package:meta/meta.dart';

import '../sheet/piece.dart';
import '../sheet/values.dart';

/// L'heure, donnée de l'extérieur : le moteur ne lit jamais celle du système.
abstract interface class Clock {
  Duration get now;
}

enum Mode { listen, learn, take }

/// Les mains que l'utilisateur travaille. Tok joue l'autre.
enum PlayedHands {
  right('Main droite'),
  left('Main gauche'),
  both('Les deux mains');

  const PlayedHands(this.text);
  final String text;

  /// La main droite d'abord, si elle joue.
  static PlayedHands toBegin(Set<Hand> hands) => hands.contains(Hand.right) ? right : left;

  bool includes(Hand hand) => this == both || name == hand.name;

  PlayedHands get next => values[(index + 1) % values.length];
}

/// Le tempo, en pour cent de celui du morceau : de 40 à 120, par pas de 10.
extension type const Speed._(int percent) {
  factory Speed(int percent) {
    if (percent < min || percent > max || percent % steps != 0) {
      throw ArgumentError.value(percent, 'vitesse');
    }
    return Speed._(percent);
  }

  static const min = 40;
  static const max = 120;
  static const steps = 10;
  static const initial = Speed._(70);

  /// Après la plus rapide, on revient à la plus lente.
  Speed get next => Speed._(percent >= max ? min : percent + steps);

  Tempo de(Tempo tempo) => tempo.times(percent / 100);
}

/// La force d'une touche, de 0 à 1.
extension type const Force._(double value) {
  factory Force(double value) => Force._(value.isNaN ? 0 : value.clamp(0, 1).toDouble());

  static const average = Force._(0.6);
  static const soft = Force._(0.45);
}

/// En pour cent.
extension type const Score._(int value) {
  factory Score(int value) =>
      value < 0 || value > 100 ? throw RangeError.range(value, 0, 100, 'score') : Score._(value);

  /// Apprendre : chaque erreur pèse autant qu'une note.
  factory Score.learn({required int notes, required int mistakes}) =>
      Score((100 * notes / (notes + mistakes)).round());

  /// Prise : une erreur coûte une demi-note.
  factory Score.take({required int correct, required int mistakes, required int notes}) {
    final raw = (100 * (correct - 0.5 * mistakes) / notes).round();
    return Score(raw < 0 ? 0 : raw);
  }

  static const toEngrave = 80;

  bool get low => value >= toEngrave;

  /// Le nombre de notes justes qu'il fallait pour graver.
  static int correctToEngrave({required int mistakes, required int notes}) {
    var correct = 0;
    while (correct < notes && !Score.take(correct: correct, mistakes: mistakes, notes: notes).low) {
      correct++;
    }
    return correct;
  }
}

/// Les notes à jouer en même temps.
@immutable
class NoteStep {
  const NoteStep(this.notes);

  /// En noires : en dessous, deux notes commencent ensemble.
  static const gap = 0.02;

  final List<Note> notes;

  Beat get start => notes.first.start;

  /// [notes] est dans l'ordre du temps. Les petites notes ne sont jamais exigées.
  static List<NoteStep> group(Iterable<Note> notes) {
    final groups = <List<Note>>[];
    for (final n in notes.where((n) => !n.grace)) {
      final using = groups.lastOrNull;
      if (using != null && n.start.value - using.first.start.value < gap) {
        using.add(n);
      } else {
        groups.add([n]);
      }
    }
    return [for (final g in groups) NoteStep(List.unmodifiable(g))];
  }
}
