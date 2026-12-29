import 'dart:math';

import 'package:tok_domain/tok_domain.dart';
import 'package:xml/xml.dart';

const _semitones = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11};
const _inBeats = {'whole': 4.0, 'half': 2.0, 'quarter': 1.0, 'eighth': 0.5, '16th': 0.25};

/// Lit un MusicXML par parties (`score-partwise`).
ParsedSheet readMusicXml(String text, String defaultTitle) {
  final root = XmlDocument.parse(text).rootElement;
  if (root.localName != 'score-partwise') throw FormatException('racine ${root.localName}');
  final runs = root.findElements('part').toList();
  final ids = _Ids(root);
  final reads = [for (final (rank, run) in runs.indexed) _Run(rank, ids)..read(run)];
  final composer = root
      .findAllElements('creator')
      .where((e) => e.getAttribute('type') == 'composer')
      .firstOrNull;
  return ParsedSheet(
    title: _title(root) ?? defaultTitle,
    composer: composer?.innerText.trim() ?? '',
    tempo: _tempo(root) ?? Tempo.sheetDefault,
    measures: _measures(reads),
    notes: [for (final l in reads) ...l.notes],
    pedals: [for (final l in reads) ...l.pedals],
  );
}

String? _title(XmlElement root) {
  final title = root.getElement('work')?._text('work-title');
  if (title != null && title.isNotEmpty) return title;
  final movement = root._text('movement-title');
  return movement == null || movement.isEmpty ? null : movement;
}

Tempo? _tempo(XmlElement root) {
  for (final e in root.descendantElements) {
    if (e.localName == 'sound') {
      final tempo = double.tryParse(e.getAttribute('tempo') ?? '');
      if (tempo != null && tempo > 0) return Tempo(tempo);
    }
    if (e.localName == 'metronome') {
      final perMinute = double.tryParse(e._text('per-minute') ?? '');
      final unit = _inBeats[e._text('beat-unit')];
      if (perMinute == null || perMinute <= 0 || unit == null) continue;
      return Tempo(perMinute * unit * (e.getElement('beat-unit-dot') == null ? 1 : 1.5));
    }
  }
  return null;
}

/// Toutes les parties partagent les mêmes mesures.
List<Measure> _measures(List<_Run> runs) => runs.isEmpty
    ? const []
    : runs.reduce((a, b) => a.measures.length >= b.measures.length ? a : b).measures;

/// Donne un `id` aux notes qui n'en ont pas, ou qui ont celui d'une autre.
/// La règle est la même dans l'atelier : `atelier/identifiants.py`.
class _Ids {
  _Ids(XmlElement root)
    : _reserves = {for (final n in root.findAllElements('note')) ?n.getAttribute('id')};

  final Set<String> _reserves;
  final _given = <String>{};

  String forWhom(XmlElement note, int run, int measure, int rank) {
    final written = note.getAttribute('id');
    if (written != null && written.isNotEmpty && _given.add(written)) return written;
    var id = 't$run-$measure-$rank';
    while (_reserves.contains(id) || !_given.add(id)) {
      id += 'x';
    }
    return id;
  }
}

class _Run {
  _Run(this.rank, this._ids);

  final int rank;
  final _Ids _ids;
  final notes = <ParsedNote>[];
  final measures = <Measure>[];
  final pedals = <Pedal>[];

  double _divisions = 1;
  int _time = 4;
  int _unit = 4;
  double _measureStart = 0;
  double _here = 0;
  double _far = 0;
  double _noteStart = 0;
  double? _pedalStart;

  void read(XmlElement run) {
    for (final measure in run.findElements('measure')) {
      _here = _far = _measureStart;
      var noteRank = 0;
      for (final e in measure.childElements) {
        switch (e.localName) {
          case 'attributes':
            _attributes(e);
          case 'backup':
            _here = max(_measureStart, _here - _duration(e));
          case 'forward':
            _advance(_duration(e));
          case 'direction':
            _direction(e);
          case 'note':
            _note(e, measures.length + 1, ++noteRank);
        }
      }
      final expected = _time * 4 / _unit;
      final duration = _far > _measureStart ? _far - _measureStart : expected;
      measures.add(
        Measure(
          number: measures.length + 1,
          start: Beat(_measureStart),
          duration: Beat(duration),
          beats: _time,
          unit: _unit,
        ),
      );
      _measureStart += duration;
    }
    if (_pedalStart != null) pedals.add((start: _pedalStart!, end: _measureStart));
  }

  double _duration(XmlElement e) => double.parse(e._text('duration') ?? '0') / _divisions;

  void _advance(double duration) {
    _here += duration;
    _far = max(_far, _here);
  }

  void _attributes(XmlElement e) {
    final divisions = double.tryParse(e._text('divisions') ?? '');
    if (divisions != null && divisions > 0) _divisions = divisions;
    final timeSignature = e.getElement('time');
    if (timeSignature == null) return;
    // Un chiffrage composé s'écrit « 3+2 ».
    final beats = timeSignature._text('beats')?.split('+').map(int.tryParse).nonNulls ?? const [];
    final unit = int.tryParse(timeSignature._text('beat-type') ?? '');
    if (beats.isEmpty || unit == null || unit <= 0) return;
    _time = beats.reduce((a, b) => a + b);
    _unit = unit;
  }

  void _direction(XmlElement e) {
    final type = e.findAllElements('pedal').firstOrNull?.getAttribute('type');
    if (type == null) return;
    final offset = (double.tryParse(e._text('offset') ?? '') ?? 0) / _divisions;
    final time = max(0.0, _here + offset);
    if (type == 'stop' || type == 'change') {
      if (_pedalStart != null) pedals.add((start: _pedalStart!, end: time));
      _pedalStart = null;
    }
    if (type == 'start' || type == 'change') _pedalStart = time;
  }

  void _note(XmlElement e, int measure, int noteRank) {
    final grace = e.getElement('grace') != null;
    final duration = grace ? 0.0 : _duration(e);
    final chord = e.getElement('chord') != null;
    if (!chord) _noteStart = _here;
    final pitch = e.getElement('pitch');
    final id = _ids.forWhom(e, rank + 1, measure, noteRank);
    if (pitch != null && (grace || duration > 0)) {
      final ties = {for (final t in e.findElements('tie')) t.getAttribute('type')};
      notes.add(
        ParsedNote(
          id: id,
          midi: _midi(pitch),
          hand: rank == 0 && (int.tryParse(e._text('staff') ?? '') ?? 1) == 1
              ? Hand.right
              : Hand.left,
          measure: measure,
          start: _noteStart,
          duration: duration,
          grace: grace,
          startsTie: ties.contains('start'),
          endsTie: ties.contains('stop'),
        ),
      );
    }
    if (!chord) _advance(duration);
  }

  int _midi(XmlElement pitch) =>
      (int.parse(pitch._text('octave')!) + 1) * 12 +
      _semitones[pitch._text('step')]! +
      (double.tryParse(pitch._text('alter') ?? '') ?? 0).round();
}

extension on XmlElement {
  String? _text(String child) => getElement(child)?.innerText.trim();
}
