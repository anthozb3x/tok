import 'package:meta/meta.dart';

import '../sheet/piece.dart';
import '../sheet/values.dart';
import 'checkup.dart';

/// A note of the measure being corrected. Without [pitch], it is a rest.
@immutable
class DraftNote {
  const DraftNote(this.id, this.pitch, this.start, this.duration);
  final NoteId id;
  final Pitch? pitch;

  /// From the start of the measure.
  final Beat start;
  final Beat duration;
}

/// A measure, for one hand, while it is being corrected. Nothing is written before confirming:
/// every edit gives a new draft, and [previous] allows undoing.
@immutable
class Draft {
  const Draft._(this.measure, this.hand, this.notes, this.chosen, this.gestures, this.previous);

  factory Draft.de(Piece piece, {required int measure, required Hand hand, NoteId? note}) {
    final start = piece.measures[measure - 1].start;
    final notes = [
      for (final n in piece.notes)
        if (n.measure == measure && n.hand == hand && !n.grace)
          DraftNote(n.id, n.pitch, n.start - start, n.duration),
    ];
    final rank = notes.indexWhere((n) => n.id == note);
    return Draft._(measure, hand, notes, rank < 0 ? 0 : rank, const [], null);
  }

  /// The figures the editor offers, in quarter notes. Dotted, they last half as long again.
  static const figures = [Beat.four, Beat.two, Beat.one, Beat.half];

  final int measure;
  final Hand hand;
  final List<DraftNote> notes;
  final int chosen;

  /// What the atelier will have to do.
  final List<Correction> gestures;
  final Draft? previous;

  DraftNote? get note => notes.elementAtOrNull(chosen);
  bool get change => gestures.isNotEmpty;

  /// The filled duration, to tell whether time is missing or left.
  Beat get filled =>
      notes.fold(Beat.zero, (end, n) => n.start + n.duration > end ? n.start + n.duration : end);

  Draft choose(int rank) => rank < 0 || rank >= notes.length
      ? this
      : Draft._(measure, hand, notes, rank, gestures, previous);

  Draft _make(List<DraftNote> notes, int chosen, Correction gesture) => Draft._(
    measure,
    hand,
    List.unmodifiable(notes),
    notes.isEmpty ? 0 : chosen.clamp(0, notes.length - 1),
    [...gestures, gesture],
    this,
  );

  Draft changePitch(Pitch pitch) {
    final n = note;
    if (n == null || n.pitch == pitch) return this;
    return _make(
      [...notes]..[chosen] = DraftNote(n.id, pitch, n.start, n.duration),
      chosen,
      ChangeNote(n.id, pitch: pitch),
    );
  }

  /// The notes of a chord change together, and what follows shifts.
  Draft changeDuration(Beat duration) {
    final n = note;
    if (n == null || n.duration.equal(duration)) return this;
    final gap = duration.value - n.duration.value;
    return _make(
      [
        for (final m in notes)
          if (m.start.equal(n.start) && m.duration.equal(n.duration))
            DraftNote(m.id, m.pitch, m.start, duration)
          else
            _shift(m, after: n.start + n.duration, gap: gap),
      ],
      chosen,
      ChangeNote(n.id, duration: duration),
    );
  }

  Draft putRest() {
    final n = note;
    if (n == null || n.pitch == null) return this;
    if (_inChord(n)) return delete();
    return _make(
      [...notes]..[chosen] = DraftNote(n.id, null, n.start, n.duration),
      chosen,
      PutRest(n.id),
    );
  }

  Draft delete() {
    final n = note;
    if (n == null) return this;
    final gap = _inChord(n) ? 0.0 : -n.duration.value;
    return _make(
      [
        for (final m in notes)
          if (m.id != n.id) _shift(m, after: n.start + n.duration, gap: gap),
      ],
      chosen - 1,
      DeleteNote(n.id),
    );
  }

  /// A copy of the chosen note, right after it.
  Draft add() {
    final n = note;
    if (n == null) return this;
    final id = NoteId('c$measure-${gestures.length + 1}-${n.id.value}');
    final end = n.start + n.duration;
    final pitch = n.pitch ?? Pitch.middleC;
    final next = [
      for (final m in notes) _shift(m, after: end, gap: n.duration.value),
      DraftNote(id, pitch, end, n.duration),
    ]..sort((a, b) => a.start.value.compareTo(b.start.value));
    return _make(
      next,
      next.indexWhere((m) => m.id == id),
      AddNote(id, after: n.id, pitch: pitch, duration: n.duration),
    );
  }

  bool _inChord(DraftNote n) =>
      notes.any((m) => m.id != n.id && m.start.equal(n.start) && m.duration.equal(n.duration));

  static DraftNote _shift(DraftNote n, {required Beat after, required double gap}) =>
      n.start < after && !n.start.equal(after)
      ? n
      : DraftNote(n.id, n.pitch, Beat((n.start.value + gap).clamp(0, double.infinity)), n.duration);
}
