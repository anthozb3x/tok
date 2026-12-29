import 'dart:math';

import 'package:tok_domain/tok_domain.dart';

import 'midi_file.dart';

typedef _RawNote = ({int midi, double start, double end});

/// Les débuts et les fins s'arrondissent au 1/24 de noire : assez fin pour les triolets.
const _grid = 24;

/// Lit un fichier MIDI. Il n'a pas de partition, seulement des notes.
ParsedSheet readMidi(List<int> octets, String defaultTitle) {
  final file = MidiFile.read(octets);
  double beat(int tick) => (tick / file.ticksPerBeat * _grid).round() / _grid;
  final events = [for (final p in file.tracks) ...p]..sort((a, b) => a.tick.compareTo(b.tick));

  final tracks = [for (final p in file.tracks) _notes(p, beat)].where((p) => p.isNotEmpty).toList();
  final byHand = _separate(tracks);
  final end = byHand.fold(0.0, (m, n) => max(m, n.$2.end));
  final measures = _measures(events.whereType<MidiTimeSignature>(), beat, end);

  final tempo = events.whereType<MidiTempo>().firstOrNull;
  final title = file.tracks.firstOrNull?.whereType<MidiTitle>().firstOrNull?.text ?? '';
  return ParsedSheet(
    title: title.isEmpty ? defaultTitle : title,
    composer: '',
    tempo: tempo == null || tempo.microsecondsPerBeat == 0
        ? Tempo.midiDefault
        : Tempo(60e6 / tempo.microsecondsPerBeat),
    measures: measures,
    notes: [
      for (final (i, (hand, n)) in byHand.indexed)
        ParsedNote(
          id: 'n${i + 1}',
          midi: n.midi,
          hand: hand,
          measure: measures.lastWhere((m) => m.start.value <= n.start).number,
          start: n.start,
          duration: n.end - n.start,
        ),
    ],
    pedals: _pedals(events.whereType<MidiPedal>(), beat, end),
  );
}

List<_RawNote> _notes(List<MidiEvent> track, double Function(int) beat) {
  final open = <int, double>{};
  final notes = <_RawNote>[];
  void close(int midi, double time) {
    final start = open.remove(midi);
    if (start == null) return;
    notes.add((midi: midi, start: start, end: max(time, start + 1 / _grid)));
  }

  for (final e in track.whereType<MidiNote>()) {
    close(e.midi, beat(e.tick));
    if (e.pressed) open[e.midi] = beat(e.tick);
  }
  final end = track.isEmpty ? 0.0 : beat(track.last.tick);
  open.keys.toList().forEach((m) => close(m, end));
  return notes;
}

/// La piste la plus aiguë est la main droite. Seule, une piste se coupe au do central.
List<(Hand, _RawNote)> _separate(List<List<_RawNote>> tracks) {
  double average(List<_RawNote> p) => p.fold(0, (s, n) => s + n.midi) / p.length;
  final high = tracks.isEmpty ? null : tracks.reduce((a, b) => average(b) > average(a) ? b : a);
  final notes = [
    for (final p in tracks)
      for (final n in p)
        (
          (tracks.length == 1 ? n.midi >= Pitch.middleC.midi : p == high) ? Hand.right : Hand.left,
          n,
        ),
  ];
  return notes..sort((a, b) {
    final beats = a.$2.start.compareTo(b.$2.start);
    return beats != 0 ? beats : a.$2.midi.compareTo(b.$2.midi);
  });
}

List<Measure> _measures(
  Iterable<MidiTimeSignature> timeSignatures,
  double Function(int) beat,
  double end,
) {
  final measures = <Measure>[];
  final next = timeSignatures.toList();
  var start = 0.0;
  var (beats, unit) = (4, 4);
  while (start < end || measures.isEmpty) {
    while (next.isNotEmpty && beat(next.first.tick) <= start + Beat.noGap) {
      final c = next.removeAt(0);
      if (c.beats > 0) (beats, unit) = (c.beats, c.unit);
    }
    final measure = Measure(
      number: measures.length + 1,
      start: Beat(start),
      duration: Beat(beats * 4 / unit),
      beats: beats,
      unit: unit,
    );
    measures.add(measure);
    start = measure.end.value;
  }
  return measures;
}

List<Pedal> _pedals(Iterable<MidiPedal> next, double Function(int) beat, double end) {
  final pedals = <Pedal>[];
  double? start;
  for (final e in next) {
    if (e.pressed) {
      start ??= beat(e.tick);
    } else if (start != null) {
      pedals.add((start: start, end: beat(e.tick)));
      start = null;
    }
  }
  if (start != null) pedals.add((start: start, end: end));
  return pedals;
}
