import 'package:test/test.dart';
import 'package:tok_domaine/tok_domaine.dart';

NoteLue lue(
  String id,
  double debut,
  double duree, {
  int midi = 60,
  Main main = Main.droite,
  int mesure = 1,
  bool petite = false,
  bool commence = false,
  bool finit = false,
}) => NoteLue(
  id: id,
  midi: midi,
  main: main,
  mesure: mesure,
  debut: debut,
  duree: duree,
  petite: petite,
  commenceLiaison: commence,
  finitLiaison: finit,
);

List<Mesure> mesures(int n) => [
  for (var i = 0; i < n; i++) Mesure(numero: i + 1, debut: Beat(i * 4), duree: Beat(4)),
];

Morceau morceau(List<NoteLue> notes, {int longueur = 4, List<Pedale> pedales = const []}) =>
    (assembler(
      PartitionLue(
        titre: 'Essai',
        compositeur: '',
        tempo: Tempo(100),
        mesures: mesures(longueur),
        notes: notes,
        pedales: pedales,
      ),
    ) as ImportReussi).morceau;

void main() {
  test('PAR-01 les objets valeur refusent une valeur invalide', () {
    expect(() => Beat(-1), throwsArgumentError);
    expect(() => Beat(double.nan), throwsArgumentError);
    expect(() => Hauteur(128), throwsRangeError);
    expect(() => Tempo(0), throwsArgumentError);
    expect(() => IdNote(''), throwsArgumentError);
    expect(Hauteur(61).nom(), 'do♯');
    expect(Hauteur(67).nom(NomDesNotes.anglais), 'G');
    expect(Tempo(120).duree(Beat(1)), const Duration(milliseconds: 500));
    expect(Tempo(120).beats(const Duration(seconds: 1)).valeur, 2);
  });

  test('PAR-03 trois notes liées en font une seule, et les id absorbés restent', () {
    final m = morceau([
      lue('a', 0, 4, commence: true),
      lue('b', 4, 4, mesure: 2, commence: true, finit: true),
      lue('c', 8, 1, mesure: 3, finit: true),
      lue('d', 9, 1, mesure: 3),
    ]);
    expect(m.notes, hasLength(2));
    expect(m.notes.first.id.valeur, 'a');
    expect(m.notes.first.duree.valeur, 9);
    expect(m.notes.first.mesure, 1);
    expect(m.notes.first.liees.map((i) => i.valeur), ['b', 'c']);
  });

  test('PAR-03 une liaison sans suite ou sans début ne perd aucune note', () {
    final m = morceau([
      lue('a', 0, 1, commence: true),
      lue('b', 2, 1, finit: true),
      lue('c', 3, 1, midi: 62, finit: true),
    ]);
    expect(m.notes.map((n) => n.id.valeur), ['a', 'b', 'c']);
    expect(m.notes.every((n) => n.liees.isEmpty), isTrue);
  });

  test('PAR-05 les petites notes se placent juste avant leur note', () {
    final m = morceau([
      lue('p1', 2, 0, petite: true, midi: 62),
      lue('p2', 2, 0, petite: true, midi: 64),
      lue('n', 2, 1),
      lue('p0', 0, 0, petite: true),
    ]);
    final petites = m.notes.where((n) => n.petite && n.id.valeur != 'p0').toList();
    expect(petites.map((n) => (n.id.valeur, n.debut.valeur)), [('p1', 1.75), ('p2', 1.875)]);
    expect(m.notes.firstWhere((n) => n.id.valeur == 'p0').debut, Beat.zero);
    expect(m.notes.firstWhere((n) => n.id.valeur == 'n').petite, isFalse);
  });

  test('PAR-06 la pédale allonge la résonance, pas la durée', () {
    final m = morceau(
      [lue('a', 0, 1), lue('b', 1, 1), lue('c', 5, 1, mesure: 2)],
      pedales: [(debut: 0, fin: 4)],
    );
    expect(m.notes.map((n) => n.duree.valeur), [1, 1, 1]);
    expect(m.notes.map((n) => n.resonance.valeur), [4, 3, 1]);
  });

  test('PAR-10 un morceau se découpe en passages de quatre mesures', () {
    final m = morceau([lue('a', 0, 1), lue('z', 36, 1, mesure: 10)], longueur: 10);
    expect(m.passages.map((p) => (p.numero, p.premiere, p.derniere)), [
      (1, 1, 4),
      (2, 5, 8),
      (3, 9, 10),
    ]);
    expect(m.notesDe(m.passages.last).single.id.valeur, 'z');
    expect(m.passages.last.fin.valeur, 40);
  });

  test('PAR-11 une partition sans note donne une raison claire', () {
    final resultat = assembler(
      PartitionLue(
        titre: '',
        compositeur: '',
        tempo: Tempo(100),
        mesures: mesures(1),
        notes: const [],
      ),
    );
    expect(resultat, isA<EchecImport>());
    expect((resultat as EchecImport).message, contains('aucune note'));
  });
}
