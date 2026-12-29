import 'package:test/test.dart';
import 'package:tok_domain/tok_domain.dart';

ParsedNote read(
  String id,
  double start,
  double duration, {
  int midi = 60,
  Hand hand = Hand.right,
  int measure = 1,
  bool grace = false,
  bool starts = false,
  bool ends = false,
}) => ParsedNote(
  id: id,
  midi: midi,
  hand: hand,
  measure: measure,
  start: start,
  duration: duration,
  grace: grace,
  startsTie: starts,
  endsTie: ends,
);

List<Measure> measures(int n) => [
  for (var i = 0; i < n; i++) Measure(number: i + 1, start: Beat(i * 4), duration: Beat(4)),
];

Piece piece(List<ParsedNote> notes, {int length = 4, List<Pedal> pedals = const []}) => (assemble(
  ParsedSheet(
    title: 'Essai',
    composer: '',
    tempo: Tempo(100),
    measures: measures(length),
    notes: notes,
    pedals: pedals,
  ),
) as ImportSucceeded).piece;

void main() {
  test('PAR-01 les objets valeur refusent une valeur invalide', () {
    expect(() => Beat(-1), throwsArgumentError);
    expect(() => Beat(double.nan), throwsArgumentError);
    expect(() => Pitch(128), throwsRangeError);
    expect(() => Tempo(0), throwsArgumentError);
    expect(() => NoteId(''), throwsArgumentError);
    expect(Pitch(61).name(), 'do♯');
    expect(Pitch(67).name(NoteNames.english), 'G');
    expect(Tempo(120).duration(Beat(1)), const Duration(milliseconds: 500));
    expect(Tempo(120).beats(const Duration(seconds: 1)).value, 2);
  });

  test('PAR-03 trois notes liées en font une seule, et les id absorbés restent', () {
    final m = piece([
      read('a', 0, 4, starts: true),
      read('b', 4, 4, measure: 2, starts: true, ends: true),
      read('c', 8, 1, measure: 3, ends: true),
      read('d', 9, 1, measure: 3),
    ]);
    expect(m.notes, hasLength(2));
    expect(m.notes.first.id.value, 'a');
    expect(m.notes.first.duration.value, 9);
    expect(m.notes.first.measure, 1);
    expect(m.notes.first.tied.map((i) => i.value), ['b', 'c']);
  });

  test('PAR-03 une liaison sans suite ou sans début ne perd aucune note', () {
    final m = piece([
      read('a', 0, 1, starts: true),
      read('b', 2, 1, ends: true),
      read('c', 3, 1, midi: 62, ends: true),
    ]);
    expect(m.notes.map((n) => n.id.value), ['a', 'b', 'c']);
    expect(m.notes.every((n) => n.tied.isEmpty), isTrue);
  });

  test('PAR-05 les petites notes se placent juste avant leur note', () {
    final m = piece([
      read('p1', 2, 0, grace: true, midi: 62),
      read('p2', 2, 0, grace: true, midi: 64),
      read('n', 2, 1),
      read('p0', 0, 0, grace: true),
    ]);
    final graceNotes = m.notes.where((n) => n.grace && n.id.value != 'p0').toList();
    expect(graceNotes.map((n) => (n.id.value, n.start.value)), [('p1', 1.75), ('p2', 1.875)]);
    expect(m.notes.firstWhere((n) => n.id.value == 'p0').start, Beat.zero);
    expect(m.notes.firstWhere((n) => n.id.value == 'n').grace, isFalse);
  });

  test('PAR-06 la pédale allonge la résonance, pas la durée', () {
    final m = piece(
      [read('a', 0, 1), read('b', 1, 1), read('c', 5, 1, measure: 2)],
      pedals: [(start: 0, end: 4)],
    );
    expect(m.notes.map((n) => n.duration.value), [1, 1, 1]);
    expect(m.notes.map((n) => n.resonance.value), [4, 3, 1]);
  });

  test('PAR-10 un morceau se découpe en passages de quatre mesures', () {
    final m = piece([read('a', 0, 1), read('z', 36, 1, measure: 10)], length: 10);
    expect(m.passages.map((p) => (p.number, p.first, p.last)), [(1, 1, 4), (2, 5, 8), (3, 9, 10)]);
    expect(m.notesOf(m.passages.last).single.id.value, 'z');
    expect(m.passages.last.end.value, 40);
  });

  test('PAR-11 une partition sans note donne une raison claire', () {
    final result = assemble(
      ParsedSheet(
        title: '',
        composer: '',
        tempo: Tempo(100),
        measures: measures(1),
        notes: const [],
      ),
    );
    expect(result, isA<ImportFailure>());
    expect((result as ImportFailure).message, contains('aucune note'));
  });
}
