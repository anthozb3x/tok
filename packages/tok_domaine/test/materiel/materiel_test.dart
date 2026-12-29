import 'package:test/test.dart';
import 'package:tok_domaine/tok_domaine.dart';

class SonFaux implements SortieSon {
  final gestes = <String>[];
  int _voix = 0;

  @override
  Voix? jouer(Hauteur hauteur, Force force) {
    gestes.add('joue ${hauteur.midi}');
    return Voix(++_voix);
  }

  @override
  void relacher(Voix voix) => gestes.add('éteint ${voix.id}');
  @override
  void battre({required bool premier}) => gestes.add(premier ? 'tic' : 'tac');
  @override
  Future<EtatSon> preparer() async => EtatSon.pret;
  @override
  void regler(double volume) {}
  @override
  Duration get tampon => Duration.zero;
  @override
  List<String> get sorties => const [];
  @override
  Future<void> choisirSortie(String? nom) async {}
  @override
  Future<void> fermer() async {}
}

void main() {
  final (do_, mi) = (Hauteur(60), Hauteur(64));
  late SonFaux son;
  late Instrument instrument;
  setUp(() => instrument = Instrument(son = SonFaux()));

  test('MAT-04 la pédale garde les notes jusqu’à ce qu’on la lâche', () {
    instrument
      ..pedale(enfoncee: true)
      ..enfoncer(do_, Force.moyenne)
      ..relacher(do_)
      ..enfoncer(mi, Force.moyenne);
    expect(son.gestes, ['joue 60', 'joue 64']);
    // La touche encore enfoncée continue de sonner.
    instrument.pedale(enfoncee: false);
    expect(son.gestes.last, 'éteint 1');
    expect(son.gestes, hasLength(3));
    instrument.relacher(mi);
    expect(son.gestes.last, 'éteint 2');
  });

  test('MAT-06 une partie enregistrée se rejoue à son heure', () async {
    const ms = Duration(milliseconds: 1);
    final source = PartieEnregistree([
      NoteJouee(ms * 20, do_, Force.moyenne, enfoncee: true),
      NoteJouee.relachee(ms * 60, do_),
    ]);
    final recus = <Geste>[];
    final reunies = SourcesReunies([source, PartieEnregistree(const [])]);
    reunies.gestes.listen(recus.add);
    source.lancer();
    expect(recus, isEmpty);
    await Future<void>.delayed(ms * 40);
    expect(recus.map((g) => (g as NoteJouee).enfoncee), [true]);
    await Future<void>.delayed(ms * 60);
    expect(recus.map((g) => (g as NoteJouee).enfoncee), [true, false]);
    await reunies.fermer();
  });

  test('MAT-08 relâcher éteint la note, et la rejouer éteint l’ancienne', () {
    instrument
      ..enfoncer(do_, Force.moyenne)
      ..enfoncer(do_, Force.moyenne)
      ..relacher(do_);
    expect(son.gestes, ['joue 60', 'éteint 1', 'joue 60', 'éteint 2']);
  });

  test('MAT-09 avec « Mon piano », Tok joue seulement sa part et le métronome', () {
    instrument.sonDuJoueur = false;
    instrument
      ..enfoncer(do_, Force.moyenne)
      ..relacher(do_)
      ..tokJoue(mi, Force.douce)
      ..battre(premier: true)
      ..tokRelache(mi);
    expect(son.gestes, ['joue 64', 'tic', 'éteint 1']);
  });

  test('MAT-01 un clavier a une étendue d’au moins deux octaves', () {
    expect(EtendueClavier.complete.touches, 61);
    expect(EtendueClavier(Hauteur(21), Hauteur(108)).comprend(Hauteur(108)), isTrue);
    expect(EtendueClavier.complete.comprend(Hauteur(35)), isFalse);
    expect(() => EtendueClavier(do_, mi), throwsArgumentError);
  });
}
