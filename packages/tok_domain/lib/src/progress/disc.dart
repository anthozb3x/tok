import 'package:meta/meta.dart';

import '../play/events.dart';
import '../play/play_values.dart';
import '../sheet/piece.dart';
import '../sheet/values.dart';
import '../repertoire/repertoire.dart';

/// A take kept on the disc, with its date.
@immutable
class Groove {
  const Groove(this.take, this.date);
  final Take take;
  final DateTime date;
}

/// The progress of a piece: one slot per passage.
@immutable
class Disc {
  Disc(this.passages, [Iterable<Groove> takes = const []])
    : takes = List.unmodifiable([
        for (final t in takes)
          if (t.take.passage >= 1 && t.take.passage <= passages) t,
      ]);

  final int passages;

  /// The best take of every passage with every choice of hands, the oldest first.
  final List<Groove> takes;

  /// The take each passage shows, by number: the best one, the latest in case of a tie.
  late final Map<int, Groove> grooves = () {
    final best = <int, Groove>{};
    for (final t in takes) {
      final former = best[t.take.passage]?.take.score.value ?? 0;
      if (t.take.score.value >= former) best[t.take.passage] = t;
    }
    return Map<int, Groove>.unmodifiable({for (var p = 1; p <= passages; p++) p: ?best[p]});
  }();

  int get engraved => grooves.length;
  bool get complete => passages > 0 && engraved == passages;
  Take? take(int passage) => grooves[passage]?.take;

  /// The best take of a passage with exactly these hands.
  Take? takeWith(int passage, PlayedHands hands) =>
      takes.map((t) => t.take).where((t) => t.passage == passage && t.hands == hands).firstOrNull;

  /// The hands a passage is engraved with. Both say it all.
  List<PlayedHands> handsOf(int passage) => takeWith(passage, PlayedHands.both) != null
      ? const [PlayedHands.both]
      : [
          for (final hands in const [PlayedHands.right, PlayedHands.left])
            if (takeWith(passage, hands) != null) hands,
        ];

  /// The force of every note played in the take of a passage, to hear it again.
  Map<NoteId, Force> forces(Piece piece, int passage) {
    final take = this.take(passage);
    if (take == null) return const {};
    final notes = [
      for (final n in piece.notesOf(piece.passages[passage - 1]))
        if (!n.grace && take.hands.includes(n.hand)) n,
    ];
    // The piece has changed since: we no longer know whose forces these are.
    if (notes.length != take.velocities.length) return const {};
    return {
      for (final (i, n) in notes.indexed)
        if (take.velocities[i].value > 0) n.id: take.velocities[i],
    };
  }

  /// The same for the whole piece.
  Map<NoteId, Force> allForces(Piece piece) => {
    for (final p in piece.passages) ...forces(piece, p.number),
  };

  Score? get bestScore => grooves.isEmpty
      ? null
      : grooves.values.map((s) => s.take.score).reduce((a, b) => a.value >= b.value ? a : b);

  /// The first passage to engrave, or the very first if the disc is complete.
  int get next {
    for (var p = 1; p <= passages; p++) {
      if (!grooves.containsKey(p)) return p;
    }
    return 1;
  }

  /// Keeps [take] if it equals or beats the former one with the same hands.
  Engraving engrave(Take take, DateTime date) {
    if (!take.score.engraves) throw ArgumentError.value(take.score, 'score');
    final shown = this.take(take.passage);
    final best = shown != null && shown.score.value > take.score.value ? shown : null;
    final former = takeWith(take.passage, take.hands);
    if (former != null && former.score.value > take.score.value) {
      return Engraving(this, best: best);
    }
    return Engraving(
      Disc(passages, [...takes.where((t) => !identical(t.take, former)), Groove(take, date)]),
      best: best,
    );
  }

  /// The same disc after a correction or a new import.
  Disc withPassages(int number, {Set<int> erased = const {}}) =>
      Disc(number, takes.where((t) => !erased.contains(t.take.passage)));
}

/// What a new take gives.
@immutable
class Engraving {
  const Engraving(this.disc, {this.best});
  final Disc disc;

  /// The take the passage still shows, because it is better.
  final Take? best;
}

/// A piece of the repertoire, with what is engraved of it.
@immutable
class Shelving {
  const Shelving(this.card, this.disc);
  final PieceCard card;
  final Disc disc;
}

/// The time spent playing, day by day.
@immutable
class PlayTime {
  const PlayTime([this.days = const {}]);

  /// Per day, at midnight.
  final Map<DateTime, Duration> days;

  static DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);

  PlayTime add(DateTime date, Duration duration) =>
      PlayTime({...days, day(date): (days[day(date)] ?? Duration.zero) + duration});

  /// The last seven days, the oldest first.
  List<(DateTime, Duration)> week(DateTime today) => [
    for (var i = 6; i >= 0; i--)
      if (DateTime(today.year, today.month, today.day - i) case final j)
        (j, days[j] ?? Duration.zero),
  ];
}

/// Counts the time really played: beyond [patience] without anything, the player has left.
class PlayCounter {
  PlayCounter(this._clock);

  static const patience = Duration(seconds: 30);

  final Clock _clock;
  Duration? _last;
  Duration _total = Duration.zero;

  /// Something has just happened: a note, a step, a beat.
  void sign() {
    final now = _clock.now;
    final since = now - (_last ?? now);
    _total += since > patience ? patience : since;
    _last = now;
  }

  /// Returns the counted time and starts from zero.
  Duration stop() {
    if (_last != null) sign();
    final total = _total;
    _last = null;
    _total = Duration.zero;
    return total;
  }
}

/// Today's date, given from outside.
abstract interface class Calendar {
  DateTime get today;
}

/// Keeps the discs and the play time.
abstract interface class ProgressRepository {
  Future<Disc> read(PieceId id, {required int passages});
  Future<void> keep(PieceId id, Disc disc);
  Future<void> forget(PieceId id);
  Future<PlayTime> playTime();
  Future<void> addTime(DateTime date, Duration duration);
  Future<PieceId?> lastPiece();
  Future<void> holdLast(PieceId id);

  /// The unreadable files set aside since launch.
  List<String> get damaged;
}
