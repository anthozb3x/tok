import 'package:meta/meta.dart';

import '../play/events.dart';
import '../play/play_values.dart';
import '../sheet/piece.dart';
import '../sheet/values.dart';
import '../repertoire/repertoire.dart';

/// Une prise gardée sur le disque, avec sa date.
@immutable
class Groove {
  const Groove(this.take, this.date);
  final Take take;
  final DateTime date;
}

/// La progression d'un morceau : un emplacement par passage.
@immutable
class Disc {
  Disc(this.passages, [Map<int, Groove> grooves = const {}])
    : grooves = Map.unmodifiable({
        for (final MapEntry(:key, :value) in grooves.entries)
          if (key >= 1 && key <= passages) key: value,
      });

  final int passages;

  /// Par numéro de passage.
  final Map<int, Groove> grooves;

  int get engraved => grooves.length;
  bool get complete => passages > 0 && engraved == passages;
  Take? take(int passage) => grooves[passage]?.take;

  /// La force de chaque note jouée dans la prise d'un passage, pour la réentendre.
  Map<NoteId, Force> forces(Piece piece, int passage) {
    final take = this.take(passage);
    if (take == null) return const {};
    final notes = [
      for (final n in piece.notesOf(piece.passages[passage - 1]))
        if (!n.grace && take.hands.includes(n.hand)) n,
    ];
    // Le morceau a changé depuis : on ne sait plus à qui sont les forces.
    if (notes.length != take.velocities.length) return const {};
    return {
      for (final (i, n) in notes.indexed)
        if (take.velocities[i].value > 0) n.id: take.velocities[i],
    };
  }

  Score? get bestScore => grooves.isEmpty
      ? null
      : grooves.values.map((s) => s.take.score).reduce((a, b) => a.value >= b.value ? a : b);

  /// Le premier passage à graver, ou le premier de tous si le disque est complet.
  int get next {
    for (var p = 1; p <= passages; p++) {
      if (!grooves.containsKey(p)) return p;
    }
    return 1;
  }

  /// Garde [prise] si elle égale ou dépasse l'ancienne.
  Engraving engrave(Take take, DateTime date) {
    if (!take.score.low) throw ArgumentError.value(take.score, 'score');
    final former = this.take(take.passage);
    if (former != null && former.score.value > take.score.value) {
      return Engraving(this, best: former);
    }
    return Engraving(Disc(passages, {...grooves, take.passage: Groove(take, date)}));
  }

  /// Le même disque après une correction ou un nouvel import.
  Disc withPassages(int number, {Set<int> erased = const {}}) => Disc(number, {
    for (final MapEntry(:key, :value) in grooves.entries)
      if (!erased.contains(key)) key: value,
  });
}

/// Ce que donne une nouvelle prise.
@immutable
class Engraving {
  const Engraving(this.disc, {this.best});
  final Disc disc;

  /// L'ancienne prise, restée parce qu'elle était meilleure.
  final Take? best;
}

/// Un morceau du répertoire, avec ce qui en est gravé.
@immutable
class Shelving {
  const Shelving(this.card, this.disc);
  final PieceCard card;
  final Disc disc;
}

/// Le temps passé à jouer, jour par jour.
@immutable
class PlayTime {
  const PlayTime([this.days = const {}]);

  /// Par jour, à minuit.
  final Map<DateTime, Duration> days;

  static DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);

  PlayTime add(DateTime date, Duration duration) =>
      PlayTime({...days, day(date): (days[day(date)] ?? Duration.zero) + duration});

  /// Les sept derniers jours, le plus ancien d'abord.
  List<(DateTime, Duration)> week(DateTime today) => [
    for (var i = 6; i >= 0; i--)
      if (DateTime(today.year, today.month, today.day - i) case final j)
        (j, days[j] ?? Duration.zero),
  ];
}

/// Compte le temps vraiment joué : au-delà de [patience] sans rien, on est parti.
class PlayCounter {
  PlayCounter(this._clock);

  static const patience = Duration(seconds: 30);

  final Clock _clock;
  Duration? _last;
  Duration _total = Duration.zero;

  /// Quelque chose vient de se passer : une note, un pas, un battement.
  void sign() {
    final now = _clock.now;
    final since = now - (_last ?? now);
    _total += since > patience ? patience : since;
    _last = now;
  }

  /// Rend le temps compté et repart de zéro.
  Duration stop() {
    if (_last != null) sign();
    final total = _total;
    _last = null;
    _total = Duration.zero;
    return total;
  }
}

/// La date du jour, donnée de l'extérieur.
abstract interface class Calendar {
  DateTime get today;
}

/// Garde les disques et le temps de jeu.
abstract interface class ProgressRepository {
  Future<Disc> read(PieceId id, {required int passages});
  Future<void> keep(PieceId id, Disc disc);
  Future<void> forget(PieceId id);
  Future<PlayTime> playTime();
  Future<void> addTime(DateTime date, Duration duration);
  Future<PieceId?> lastPiece();
  Future<void> holdLast(PieceId id);

  /// Les fichiers illisibles mis de côté depuis le lancement.
  List<String> get damaged;
}
