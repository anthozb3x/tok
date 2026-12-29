import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domain/tok_domain.dart';
import 'package:tok_infra/tok_infra.dart';

import 'files.dart';

const reader = FileReader();

Piece readXml(String body, {String name = 'essai.musicxml'}) =>
    (reader.read(utf8.encode(body), name) as ImportSucceeded).piece;

Piece readMid(List<int> octets) => (reader.read(octets, 'essai.mid') as ImportSucceeded).piece;

FailureReason failure(List<int> octets, String name) =>
    (reader.read(octets, name) as ImportFailure).reason;

List<(int, double, double)> notes(Piece m) => [
  for (final n in m.notes) (n.pitch.midi, n.start.value, n.duration.value),
];

void main() {
  final ode = File('../../morceaux/ode-a-la-joie/source.musicxml').readAsBytesSync();

  test('PAR-01 un MusicXML donne le titre, le compositeur, le tempo, les mesures et les notes', () {
    final m = readXml(
      sheet(
        measure(
          '$attributes<direction><sound tempo="72"/></direction>${note('C4', 2)}${note('F#4', 6)}',
        ),
        header:
            '<work><work-title>Valse</work-title></work><identification>'
            '<creator type="composer">Moi</creator></identification>',
      ),
    );
    expect((m.title, m.composer, m.tempo.perMinute), ('Valse', 'Moi', 72));
    expect(m.measures.single.duration.value, 4);
    expect(notes(m), [(60, 0, 1), (66, 1, 3)]);
    expect(m.notes.first.measure, 1);
    // Le tempo peut aussi être une indication de métronome.
    final eighth = readXml(
      sheet(
        measure(
          '$attributes<direction><direction-type><metronome><beat-unit>half</beat-unit>'
          '<per-minute>60</per-minute></metronome></direction-type></direction>${note('C4', 8)}',
        ),
      ),
    );
    expect(eighth.tempo.perMinute, 120);
    expect(eighth.title, 'essai');
  });

  test('PAR-02 retours, avances, accords, voix et divisions donnent les bons débuts', () {
    final m = readXml(
      sheet(
        measure(
              '$attributes${note('C5', 4)}${note('E5', 4, 'chord')}${note('D5', 4)}'
              '<backup><duration>8</duration></backup>'
              '<forward><duration>2</duration></forward>${note('G4', 2)}',
            ) +
            measure(
              '<attributes><divisions>4</divisions></attributes>${note('C5', 4)}$rest4${note('D5', 8)}',
            ),
      ),
    );
    expect(notes(m), [(72, 0, 2), (76, 0, 2), (67, 1, 1), (74, 2, 2), (72, 4, 1), (74, 6, 2)]);
  });

  test('PAR-03 les notes liées du fichier se rejoignent', () {
    final m = readXml(
      sheet(
        measure('$attributes${note('C4', 8, 'tie type="start"')}') +
            measure('${note('C4', 4, 'tie type="stop"')}${note('D4', 4)}'),
      ),
    );
    expect(notes(m), [(60, 0, 6), (62, 6, 2)]);
    expect(m.notes.first.tied, hasLength(1));
  });

  test('PAR-04 la portée ou la partie donne la main', () {
    final staves = readXml(
      sheet(
        measure(
          '$attributes${note('C5', 8, '', 1)}<backup><duration>8</duration></backup>${note('C3', 8, '', 2)}',
        ),
      ),
    );
    expect(staves.notes.map((n) => (n.pitch.midi, n.hand)), [(48, Hand.left), (72, Hand.right)]);
    final runs = readXml(
      '<score-partwise><part id="A">${measure('$attributes${note('C5', 8)}')}</part>'
      '<part id="B">${measure('$attributes${note('C3', 8)}')}</part></score-partwise>',
    );
    expect(runs.notes.map((n) => n.hand), [Hand.left, Hand.right]);
  });

  test('PAR-05 une petite note est marquée et ne décale rien', () {
    final m = readXml(sheet(measure('$attributes${note('C4', 4)}$grace${note('E4', 4)}')));
    expect(m.notes.map((n) => (n.grace, n.start.value)), [(false, 0), (true, 1.875), (false, 2)]);
  });

  test('PAR-06 la pédale écrite allonge la résonance', () {
    final m = readXml(
      sheet(
        measure(
          '$attributes${pedal('start')}${note('C4', 2)}${note('D4', 2)}${pedal('stop')}${note('E4', 4)}',
        ),
      ),
    );
    expect(m.notes.map((n) => (n.duration.value, n.resonance.value)), [(1, 2), (1, 1), (2, 2)]);
  });

  test('PAR-07 un .mxl donne la même chose que son contenu', () {
    final archive = Archive()
      ..addFile(
        ArchiveFile.string(
          'META-INF/container.xml',
          '<container><rootfiles><rootfile full-path="ode.xml"/></rootfiles></container>',
        ),
      )
      ..addFile(ArchiveFile.bytes('ode.xml', ode));
    final mxl = reader.read(ZipEncoder().encode(archive), 'ode.mxl') as ImportSucceeded;
    final xml = reader.read(ode, 'ode.musicxml') as ImportSucceeded;
    expect(notes(mxl.piece), notes(xml.piece));
  });

  test('PAR-08 un MIDI à deux pistes : la plus aiguë est la main droite', () {
    final m = readMid(
      midi([
        [...on(0, 40), ...off(96, 40)],
        [...on(0, 72), ...off(95, 72), ...on(1, 74), ...off(96, 74)],
        // Le canal 10 est la batterie.
        [0, 0x99, 36, 90, 96, 0x89, 36, 0],
      ]),
    );
    expect(m.notes.map((n) => (n.pitch.midi, n.hand)), [
      (40, Hand.left),
      (72, Hand.right),
      (74, Hand.right),
    ]);
  });

  test('PAR-08 une seule piste se coupe au do 60, et les débuts s’arrondissent', () {
    final m = readMid(
      midi([
        [...on(1, 59), ...off(95, 59), ...on(33, 60), ...off(63, 60)],
      ]),
    );
    expect(m.notes.map((n) => n.hand), [Hand.left, Hand.right]);
    expect(m.notes.first.start.value, 0);
    // 129 ticks sur 96 : 1,34 noire, soit 32/24.
    expect(m.notes.last.start.value, closeTo(32 / 24, 1e-9));
  });

  test('PAR-08 le statut répété, la pédale et le chiffrage sont compris', () {
    final m = readMid(
      midi([
        [
          ...[0, 0xFF, 0x58, 4, 3, 2, 24, 8],
          ...[0, 0xB0, 64, 127],
          ...[0, 0x90, 60, 80, 96, 60, 0],
          ...[0x81, 0x40, 0xB0, 64, 0],
          ...[0, 0x90, 62, 80, 96, 62, 0],
        ],
      ]),
    );
    expect(m.measures.map((x) => (x.beats, x.duration.value)), [(3, 3), (3, 3)]);
    expect(m.notes.first.resonance.value, 3);
    expect(m.notes.last.measure, 2);
  });

  test('PAR-09 sans tempo : 100 pour un MusicXML, 120 pour un MIDI', () {
    expect(readXml(sheet(measure('$attributes${note('C4', 8)}'))).tempo.perMinute, 100);
    final mute = [...on(0, 60), ...off(96, 60)];
    expect(readMid(midi([mute])).tempo.perMinute, 120);
    final slow = readMid(
      midi([
        [0, 0xFF, 0x51, 3, 0x0F, 0x42, 0x40, ...mute],
      ]),
    );
    expect(slow.tempo.perMinute, 60);
  });

  test('PAR-11 un mauvais fichier donne une raison, jamais une exception', () {
    expect(failure([], 'a.musicxml'), FailureReason.empty);
    expect(failure(utf8.encode('bonjour'), 'a.musicxml'), FailureReason.unreadable);
    expect(failure(utf8.encode('<html/>'), 'a.xml'), FailureReason.unreadable);
    expect(failure(utf8.encode(sheet(measure(attributes))), 'a.musicxml'), FailureReason.noNote);
    expect(failure([1, 2, 3], 'a.mxl'), FailureReason.unreadable);
    expect(failure([1, 2, 3], 'a.mid'), FailureReason.unreadable);
    expect(failure(midi([[]]), 'a.mid'), FailureReason.noNote);
    expect(failure([1], 'a.pdf'), FailureReason.unknownFormat);
    // Un MIDI coupé n'importe où ne fait jamais tomber la lecture.
    final whole = midi([
      [...on(0, 60), ...off(96, 60)],
    ]);
    for (var i = 1; i < whole.length; i++) {
      expect(reader.read(whole.sublist(0, i), 'a.mid'), isA<ImportResult>());
    }
  });

  test('PAR-12 l’Ode à la joie a ses 81 notes, 16 mesures et 4 passages', () {
    final m = (reader.read(ode, 'ode.musicxml') as ImportSucceeded).piece;
    expect((m.title, m.composer), ('Ode à la joie', 'Ludwig van Beethoven'));
    expect((m.notes.length, m.measures.length, m.passages.length), (81, 16, 4));
    expect(m.tempo.perMinute, 100);
    int count(Passage p, Hand hand) => m.notesOf(p).where((n) => n.hand == hand).length;
    expect([for (final p in m.passages) count(p, Hand.right)], [15, 15, 17, 15]);
    expect([for (final p in m.passages) count(p, Hand.left)], [4, 5, 5, 5]);
  });

  test('PAR-13 deux lectures donnent les mêmes id, tous différents', () {
    final text = sheet(
      measure('$attributes<note id="a"><rest/><duration>2</duration></note>${note('C4', 2)}') +
          measure(
            '<note id="b"><pitch><step>C</step><octave>4</octave></pitch><duration>4</duration></note>'
            '<note id="b"><pitch><step>D</step><octave>4</octave></pitch><duration>4</duration></note>',
          ),
    );
    List<String> ids() => [for (final n in readXml(text).notes) n.id.value];
    expect(ids(), ids());
    expect(ids(), ['t1-1-2', 'b', 't1-2-2']);
    final file = midi([
      [...on(0, 60), ...off(96, 60), ...on(0, 62), ...off(96, 62)],
    ]);
    expect(readMid(file).notes.map((n) => n.id.value), ['n1', 'n2']);
  });
}
