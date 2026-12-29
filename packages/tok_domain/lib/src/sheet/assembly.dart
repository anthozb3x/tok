import 'package:meta/meta.dart';

import 'import.dart';
import 'piece.dart';
import 'values.dart';

/// Une note telle qu'elle est écrite dans le fichier, avant toute règle.
@immutable
class ParsedNote {
  const ParsedNote({
    required this.id,
    required this.midi,
    required this.hand,
    required this.measure,
    required this.start,
    required this.duration,
    this.grace = false,
    this.startsTie = false,
    this.endsTie = false,
  });

  final String id;
  final int midi;
  final Hand hand;
  final int measure;
  final double start;
  final double duration;
  final bool grace;
  final bool startsTie;
  final bool endsTie;
}

typedef Pedal = ({double start, double end});

/// Ce qu'un lecteur a trouvé dans un fichier.
@immutable
class ParsedSheet {
  const ParsedSheet({
    required this.title,
    required this.composer,
    required this.tempo,
    required this.measures,
    required this.notes,
    this.pedals = const [],
  });

  final String title;
  final String composer;
  final Tempo tempo;
  final List<Measure> measures;
  final List<ParsedNote> notes;
  final List<Pedal> pedals;
}

/// La durée donnée à une petite note.
const graceDuration = 0.125;

/// Applique les règles de la partition : liaisons, petites notes et pédale.
ImportResult assemble(ParsedSheet read) {
  if (read.notes.isEmpty) return const ImportFailure(FailureReason.noNote);
  final notes = [for (final n in _tie(_placeGraceNotes(read.notes))) _resonate(n, read.pedals)]
    ..sort(_order);
  return ImportSucceeded(
    Piece(
      title: read.title,
      composer: read.composer,
      tempo: read.tempo,
      measures: read.measures,
      notes: notes,
    ),
  );
}

int _order(Note a, Note b) {
  final order = a.start.value.compareTo(b.start.value);
  return order != 0 ? order : a.pitch.midi.compareTo(b.pitch.midi);
}

/// Les petites notes arrivent avec l'heure de la note qu'elles précèdent : elles
/// s'alignent juste avant elle, dans l'ordre d'écriture.
List<ParsedNote> _placeGraceNotes(List<ParsedNote> notes) {
  final groups = <(Hand, double), int>{};
  for (final n in notes.where((n) => n.grace)) {
    groups.update((n.hand, n.start), (v) => v + 1, ifAbsent: () => 1);
  }
  return [
    for (final n in notes)
      if (!n.grace)
        n
      else
        ParsedNote(
          id: n.id,
          midi: n.midi,
          hand: n.hand,
          measure: n.measure,
          start: _stepBack(n.start, groups.update((n.hand, n.start), (v) => v - 1) + 1),
          duration: graceDuration,
          grace: true,
        ),
  ];
}

double _stepBack(double start, int rank) {
  final moved = start - rank * graceDuration;
  return moved < 0 ? 0 : moved;
}

List<Note> _tie(List<ParsedNote> read) {
  final sorted = [...read]..sort((a, b) => a.start.compareTo(b.start));
  final open = <(Hand, int), Note>{};
  final finished = <Note>[];
  for (final read in sorted) {
    final clef = (read.hand, read.midi);
    var note = Note(
      id: NoteId(read.id),
      pitch: Pitch(read.midi),
      hand: read.hand,
      measure: read.measure,
      start: Beat(read.start),
      duration: Beat(read.duration),
      grace: read.grace,
    );
    final previous = read.endsTie ? open[clef] : null;
    if (previous != null && previous.end.equal(note.start)) {
      open.remove(clef);
      note = previous.copy(
        duration: previous.duration + note.duration,
        tied: [...previous.tied, note.id],
      );
    }
    if (read.startsTie) {
      final forgotten = open[clef];
      if (forgotten != null) finished.add(forgotten);
      open[clef] = note;
    } else {
      finished.add(note);
    }
  }
  return [...finished, ...open.values];
}

/// Une note qui finit pendant la pédale sonne jusqu'à ce qu'on la lâche.
Note _resonate(Note note, List<Pedal> pedals) {
  for (final p in pedals) {
    final end = note.end.value;
    if (end < p.start || end >= p.end || note.start.value >= p.end) continue;
    return note.copy(resonance: Beat(p.end) - note.start);
  }
  return note;
}
