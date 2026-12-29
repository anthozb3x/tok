import 'dart:async';

import 'package:test/test.dart';
import 'package:tok_application/tok_application.dart';
import 'package:tok_domaine/tok_domaine.dart';

class SonFaux implements SortieSon {
  final gestes = <String>[];
  @override
  Voix? jouer(Hauteur h, Force f) {
    gestes.add('${h.midi} à ${f.valeur}');
    return Voix(gestes.length);
  }

  @override
  void relacher(Voix voix) => gestes.add('fin');
  @override
  void battre({required bool premier}) => gestes.add('clic');
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class ProgressionFausse implements DepotProgression {
  final gardes = <Disque>[];
  Duration temps_ = Duration.zero;
  IdMorceau? dernier;
  @override
  Future<Disque> lire(IdMorceau id, {required int passages}) async =>
      gardes.lastOrNull ?? Disque(passages);
  @override
  Future<void> garder(IdMorceau id, Disque disque) async => gardes.add(disque);
  @override
  Future<void> retenirDernier(IdMorceau id) async => dernier = id;
  @override
  Future<void> ajouterTemps(DateTime date, Duration duree) async => temps_ += duree;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class MorceauxFaux implements DepotMorceaux {
  MorceauxFaux(this.ouvert);
  final MorceauOuvert ouvert;
  @override
  Future<MorceauOuvert?> ouvrir(IdMorceau id) async => id == ouvert.id ? ouvert : null;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class CalendrierFixe implements Calendrier {
  @override
  DateTime get aujourdhui => DateTime(2026, 12, 29);
}

class SourceFausse implements SourceNotes {
  final controle = StreamController<Geste>.broadcast(sync: true);
  @override
  Stream<Geste> get gestes => controle.stream;
}

void main() {
  final note = Note(
    id: IdNote('a'),
    hauteur: Hauteur(60),
    main: Main.droite,
    mesure: 1,
    debut: Beat.zero,
    duree: Beat(1),
  );
  final ouvert = MorceauOuvert(
    id: const IdMorceau('valse'),
    morceau: Morceau(
      titre: 'Valse',
      compositeur: '',
      tempo: Tempo(100),
      mesures: [Mesure(numero: 1, debut: Beat.zero, duree: Beat(4))],
      notes: [note],
    ),
    dessins: const DessinsDuMorceau(),
  );
  Prise prise(int score) => Prise(
    passage: 1,
    score: Score(score),
    mains: MainsJouees.droite,
    vitesse: Vitesse.depart,
    intensites: [Force.moyenne],
  );

  test('PRO-02 une prise égale ou meilleure est gardée, une moins bonne non', () async {
    final depot = ProgressionFausse();
    final ouvrir = OuvrirMorceau(MorceauxFaux(ouvert), depot);
    final graver = GraverPrise(depot, CalendrierFixe());
    expect(await ouvrir(const IdMorceau('absent')), isNull);
    for (final (score, gardes, meilleure) in [(90, 1, null), (90, 2, null), (85, 2, 90)]) {
      final pupitre = (await ouvrir(ouvert.id))!;
      final gravure = await graver(pupitre, prise(score));
      expect(depot.gardes, hasLength(gardes));
      expect(gravure.meilleure?.score.valeur, meilleure);
    }
    expect(depot.dernier, ouvert.id);
  });

  test('PRO-06 un temps nul ne s’écrit pas', () async {
    final depot = ProgressionFausse();
    final compter = CompterLeJeu(depot, CalendrierFixe());
    await compter(Duration.zero);
    await compter(const Duration(seconds: 3));
    expect(depot.temps_.inSeconds, 3);
  });

  test('MAT-09 Tok fait sonner sa part, et le métronome seulement si on le veut', () {
    final son = SonFaux();
    final sonner = FaireSonner(Instrument(son));
    const temps = Battement(premier: true);
    const decompte = Battement(premier: false, decompte: 2);
    sonner([TokJoue(note), temps, decompte, TokRelache(note)], metronome: false);
    expect(son.gestes, ['60 à 0.45', 'clic', 'fin']);
    son.gestes.clear();
    sonner([TokJoue(note), temps], metronome: true, intensites: {note.id: Force(1)});
    expect(son.gestes, ['60 à 1.0', 'clic']);
  });

  test('MAT-04 ce que joue l’utilisateur sonne aussitôt, pédale comprise', () {
    final son = SonFaux();
    final source = SourceFausse();
    EcouterLeJoueur(source, Instrument(son));
    source.controle
      ..add(const PedaleJouee(Duration.zero, enfoncee: true))
      ..add(NoteJouee(Duration.zero, Hauteur(60), Force(1), enfoncee: true))
      ..add(NoteJouee.relachee(Duration.zero, Hauteur(60)));
    expect(son.gestes, ['60 à 1.0']);
    source.controle.add(const PedaleJouee(Duration.zero, enfoncee: false));
    expect(son.gestes, ['60 à 1.0', 'fin']);
  });
}
