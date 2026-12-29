import 'package:test/test.dart';
import 'package:tok_domaine/tok_domaine.dart';

import 'parties.dart';

void main() {
  final ode = lireOde();

  Partie partie(
    Mode mode, {
    int passage = 1,
    MainsJouees mains = MainsJouees.droite,
    Vitesse vitesse = Vitesse.depart,
    int? mesure,
    bool decompte = true,
    bool? attendre,
    Morceau? morceau,
  }) {
    final m = morceau ?? ode;
    return Partie(
      m,
      Demande(
        passage: m.passages[passage - 1],
        mode: mode,
        mains: mains,
        vitesse: vitesse,
        mesure: mesure,
        decompte: decompte,
        // Sauf demande contraire, les prises de ces tests sont au tempo.
        attendre: attendre ?? mode != Mode.prise,
      ),
    );
  }

  List<int> hauteurs(Iterable<Note> notes) => [for (final n in notes) n.hauteur.midi];

  test('JEU-01 une séance porte sur un passage, une main, un mode et un tempo', () {
    final p = partie(Mode.apprendre, passage: 2, mains: MainsJouees.gauche, vitesse: Vitesse(100));
    expect(p.seance.position, 16);
    expect(hauteurs(p.seance.attendu!.notes), [48]);
    expect(p.seance.vitesse.pourcent, 100);
    // On peut aussi ne travailler qu'une mesure.
    final m = partie(Mode.apprendre, passage: 2, mesure: 6);
    expect(m.seance.position, 20);
    [67, 65, 64, 62].forEach(m.jouer);
    m.attendre(5000);
    expect(m.resultat!.notes, hasLength(4));
  });

  test('JEU-02 moins de 0,02 noire d’écart : un seul pas', () {
    final pas = Pas.grouper([
      note('a', 60, 0),
      note('b', 64, 0.019),
      note('c', 67, 0.02),
      note('d', 72, 1),
    ]);
    expect(pas.map((p) => p.notes.length), [2, 1, 1]);
  });

  test('JEU-03 en écoute, tout le passage est joué au tempo, avec sa résonance', () {
    final p = partie(Mode.ecouter, vitesse: Vitesse(100));
    expect(hauteurs(p.dits<TokJoue>().map((e) => e.note)), [48, 64]);
    // 100 noires par minute : une noire toutes les 600 ms.
    p.attendre(590);
    expect(p.dits<TokJoue>(), hasLength(2));
    p.attendre(20);
    expect(p.dits<TokJoue>(), hasLength(3));
    p.attendre(9600);
    expect(p.dits<TokJoue>(), hasLength(19));
    expect(p.dits<TokRelache>(), hasLength(19));
    expect(p.resultat, isNull);

    final pedale = partie(
      Mode.ecouter,
      vitesse: Vitesse(100),
      morceau: petitMorceau([note('a', 60, 0, resonance: 3)]),
    );
    pedale.attendre(2900);
    expect(pedale.dits<TokRelache>(), isEmpty);
    pedale.attendre(150);
    expect(pedale.dits<TokRelache>(), hasLength(1));
  });

  test('JEU-04 apprendre attend, et un pas se joue dans n’importe quel ordre', () {
    final accord = petitMorceau([note('a', 60, 0), note('b', 64, 0), note('c', 67, 1)]);
    final p = partie(Mode.apprendre, morceau: accord);
    p.attendre(60000);
    expect(p.seance.position, 0);
    p.jouer(64);
    expect(p.dits<PasReussi>(), isEmpty);
    p.jouer(60);
    expect(p.dits<PasReussi>(), hasLength(1));
    p.attendre(60000);
    expect(p.seance.position, 1);
    p.jouer(67);
    p.attendre(5000);
    expect(p.resultat!.score.valeur, 100);
  });

  test('JEU-05 une note inattendue est une erreur, donne les noms et ne recule pas', () {
    final p = partie(Mode.apprendre);
    p.jouer(64);
    p.attendre(1000);
    p.jouer(70);
    final fausse = p.dits<NoteFausse>().single;
    expect(fausse.hauteur.nom(), 'la♯');
    expect(fausse.attendues.map((h) => h.nom()), ['mi']);
    p.jouer(64);
    expect(p.dits<PasReussi>(), hasLength(2));
  });

  test('JEU-06 rejouer le pas d’avant est permis pendant 120 ms', () {
    for (final (ms, erreurs) in [(119, 0), (120, 1)]) {
      final p = partie(Mode.apprendre);
      [64, 64].forEach(p.jouer);
      p.horloge.avancer(ms);
      // Le pas attendu est un fa : le mi vient d'être joué.
      p.jouer(64);
      expect(p.dits<NoteFausse>(), hasLength(erreurs));
    }
  });

  test('JEU-07 Tok joue l’autre main jusqu’au pas suivant, puis attend', () {
    final m = petitMorceau([
      note('a', 72, 0),
      note('b', 74, 2),
      note('g1', 48, 0, main: Main.gauche),
      note('g2', 50, 1, main: Main.gauche),
      note('g3', 52, 2, main: Main.gauche),
    ]);
    final p = partie(Mode.apprendre, morceau: m, vitesse: Vitesse(100));
    List<int> joues() => hauteurs(p.dits<TokJoue>().map((e) => e.note));
    p.attendre(3000);
    expect(joues(), isEmpty);
    p.jouer(72);
    expect(joues(), [48]);
    p.attendre(1010);
    expect(joues(), [48, 50]);
    p.attendre(9000);
    expect(joues(), [48, 50]);
    p.jouer(74);
    expect(joues(), [48, 50, 52]);
    p.attendre(5000);
    expect(p.dits<TokRelache>(), hasLength(3));
    expect(p.seance.etat, EtatSeance.finie);
  });

  test('JEU-08 une prise commence par un décompte d’une mesure', () {
    final p = partie(Mode.prise, vitesse: Vitesse(100));
    expect(p.seance.position, -4);
    p.attendre(2399);
    expect(p.dits<Battement>().map((b) => b.decompte), [1, 2, 3, 4]);
    expect(p.dits<TokJoue>(), isEmpty);
    p.attendre(2);
    expect(p.dits<Battement>().last.decompte, isNull);
    expect(p.dits<TokJoue>(), hasLength(1));
    expect(partie(Mode.prise, decompte: false).seance.position, 0);
  });

  test('JEU-09 une note est juste à moins de 240 ms, quel que soit le tempo', () {
    for (final vitesse in [Vitesse(40), Vitesse(120)]) {
      for (final (decalage, justes) in [(-239, 1), (239, 1), (-240, 0), (240, 0)]) {
        final p = partie(
          Mode.prise,
          vitesse: vitesse,
          decompte: false,
          morceau: petitMorceau([note('z', 72, 0), note('a', 60, 2)]),
        );
        p.horloge.maintenant +=
            vitesse.de(Tempo(60)).duree(Beat(2)) + Duration(milliseconds: decalage);
        p.jouer(60);
        expect(p.dits<NoteJuste>(), hasLength(justes), reason: '$decalage ms à $vitesse');
      }
    }
  });

  test('JEU-09 la note la plus proche est choisie et ne compte qu’une fois', () {
    final p = partie(
      Mode.prise,
      decompte: false,
      vitesse: Vitesse(100),
      morceau: petitMorceau([note('a', 60, 0.0), note('b', 60, 0.3), note('c', 60, 2)]),
    );
    p.horloge.avancer(200);
    p.jouer(60);
    expect(p.dits<NoteJuste>().single.note.id.valeur, 'b');
    p.jouer(60);
    expect(p.dits<NoteJuste>().last.note.id.valeur, 'a');
    p.jouer(60);
    expect(p.dits<NoteFausse>(), hasLength(1));
  });

  test('JEU-10 une note oubliée est ratée, une note en trop est une erreur', () {
    final p = partie(Mode.prise);
    final parfaite = p.partieParfaite();
    p.rejouer([...parfaite.take(3), (parfaite[3].$1, 80), ...parfaite.skip(4)]);
    expect(p.dits<NoteRatee>().single.note.id.valeur, 'n4');
    expect(p.dits<NoteFausse>().single.attendues.single.midi, 67);
    expect((p.resultat!.justes, p.resultat!.erreurs), (14, 1));
    // (14 - 0,5) / 15
    expect(p.resultat!.score.valeur, 90);
  });

  test('JEU-11 une petite note à sa place n’est jamais une erreur', () {
    final m = petitMorceau([
      note('a', 60, 0),
      note('p', 62, 0.875, duree: 0.125, petite: true),
      note('b', 64, 1),
    ]);
    final apprendre = partie(Mode.apprendre, morceau: m);
    [60, 62, 64].forEach(apprendre.jouer);
    apprendre.attendre(6000);
    expect(apprendre.resultat!.erreurs, 0);
    expect(apprendre.resultat!.notes, hasLength(2));

    final prise = partie(Mode.prise, morceau: m, decompte: false, vitesse: Vitesse(100));
    prise.rejouer([(0, 60), (900, 62), (1000, 64)]);
    expect((prise.resultat!.erreurs, prise.resultat!.score.valeur), (0, 100));
  });

  test('JEU-12 le score d’apprendre', () {
    expect(Score.apprendre(notes: 15, erreurs: 0).valeur, 100);
    expect(Score.apprendre(notes: 15, erreurs: 3).valeur, 83);
    final p = partie(Mode.apprendre);
    for (final n in ode.notesDe(ode.passages.first).where((n) => n.main == Main.droite)) {
      if (n.id.valeur == 'n1') [90, 91, 92].forEach(p.jouer);
      p.jouer(n.hauteur.midi);
      p.attendre(200);
    }
    p.attendre(5000);
    expect(p.resultat!.score.valeur, 83);
    expect(p.dits<PassageGrave>(), isEmpty);
  });

  test('JEU-13 le score d’une prise', () {
    expect(Score.prise(justes: 15, erreurs: 0, notes: 15).valeur, 100);
    expect(Score.prise(justes: 12, erreurs: 3, notes: 15).valeur, 70);
    expect(Score.prise(justes: 1, erreurs: 9, notes: 15).valeur, 0);
  });

  test('JEU-14 il faut 80 % pour graver : 12 notes sur 15, pas 11', () {
    expect(Score(80).grave, isTrue);
    expect(Score(79).grave, isFalse);
    expect(Score.justesPourGraver(erreurs: 0, notes: 15), 12);
    for (final (justes, grave) in [(12, true), (11, false)]) {
      final p = partie(Mode.prise, passage: 2);
      p.rejouer(p.partieParfaite().take(justes).toList(), fin: 9000);
      expect(p.resultat!.justes, justes);
      expect(p.dits<PassageGrave>(), hasLength(grave ? 1 : 0));
    }
    // Une seule mesure ne grave pas tout le passage.
    final p = partie(Mode.prise, mesure: 1);
    p.rejouer(p.partieParfaite().take(4).toList(), fin: 9000);
    expect(p.resultat!.score.valeur, 100);
    expect(p.dits<PassageGrave>(), isEmpty);
  });

  test('JEU-14 la mesure qui coince est celle où il manque le plus de notes', () {
    final p = partie(Mode.prise, passage: 2);
    final touches = p.partieParfaite()..removeRange(4, 7);
    p.rejouer(touches.take(11).toList(), fin: 9000);
    expect(p.resultat!.mesureQuiCoince, 6);
  });

  test('JEU-15 une prise gravée garde l’intensité de chaque note', () {
    final p = partie(Mode.prise);
    final touches = p.partieParfaite();
    var avant = 0;
    for (final (i, (ms, midi)) in touches.indexed) {
      p.attendre(ms - avant);
      avant = ms;
      if (i != 2) p.jouer(midi, Force(i / 15));
    }
    p.attendre(5000);
    final prise = p.dits<PassageGrave>().single.prise;
    expect(prise.intensites, hasLength(15));
    expect(prise.intensites[14].valeur, closeTo(14 / 15, 1e-9));
    expect(prise.intensites[2].valeur, 0);
    expect((prise.passage, prise.score.valeur, prise.mains), (1, 93, MainsJouees.droite));
  });

  test('JEU-16 le tempo va de 40 à 120 par pas de 10, et ne bouge pas en prise', () {
    expect(Vitesse.depart.pourcent, 70);
    for (final faux in [30, 45, 130]) {
      expect(() => Vitesse(faux), throwsArgumentError);
    }
    expect(Vitesse(110).suivante.pourcent, 120);
    expect(Vitesse(120).suivante.pourcent, 40);
    final prise = partie(Mode.prise);
    expect(prise.seance.changerVitesse(Vitesse(100)), isFalse);
    expect(prise.seance.vitesse, Vitesse.depart);
    prise.seance.pause();
    expect(prise.seance.changerVitesse(Vitesse(100)), isTrue);

    final ecoute = partie(Mode.ecouter, vitesse: Vitesse(50));
    ecoute.attendre(1200);
    expect(ecoute.seance.position, closeTo(1, 0.001));
    expect(ecoute.seance.changerVitesse(Vitesse(100)), isTrue);
    ecoute.attendre(600);
    expect(ecoute.seance.position, closeTo(2, 0.001));
  });

  test('JEU-17 pause et reprise gardent la position', () {
    final ecoute = partie(Mode.ecouter, vitesse: Vitesse(100));
    ecoute.attendre(900);
    ecoute.journal.addAll(ecoute.seance.pause());
    // Rien ne continue de sonner pendant la pause.
    expect(ecoute.dits<TokRelache>(), hasLength(ecoute.dits<TokJoue>().length));
    ecoute.attendre(60000);
    expect(ecoute.seance.position, closeTo(1.5, 0.001));
    ecoute.journal.addAll(ecoute.seance.reprendre());
    ecoute.attendre(310);
    expect(ecoute.seance.position, closeTo(2, 0.03));

    final apprendre = partie(Mode.apprendre);
    apprendre.jouer(64);
    apprendre.attendre(5000);
    apprendre.seance.pause();
    apprendre.jouer(64);
    expect(apprendre.dits<PasReussi>(), hasLength(1));
    apprendre.seance.reprendre();
    apprendre.jouer(64);
    expect(apprendre.dits<PasReussi>(), hasLength(2));
  });

  test('JEU-17 une prise reprise repart du début, après un nouveau décompte', () {
    final p = partie(Mode.prise);
    p.jouer(64);
    p.attendre(5000);
    p.seance.pause();
    p.attendre(1000);
    p.journal.clear();
    p.journal.addAll(p.seance.reprendre());
    expect(p.seance.position, -4);
    p.rejouer([for (final (ms, m) in p.partieParfaite()) (ms + 6000, m)]);
    expect(p.dits<Battement>().take(4).map((b) => b.decompte), [1, 2, 3, 4]);
    expect(p.resultat!.score.valeur, 100);
  });

  test('JEU-18 si la main ne joue pas ici, la séance dit pourquoi', () {
    final m = petitMorceau([note('a', 60, 0)]);
    for (final mode in [Mode.apprendre, Mode.prise]) {
      expect(
        () => partie(mode, morceau: m, mains: MainsJouees.gauche),
        throwsA(
          isA<SeanceImpossible>().having((e) => e.message, 'message', contains('main gauche')),
        ),
      );
    }
    expect(partie(Mode.ecouter, morceau: m, mains: MainsJouees.gauche).journal, isNotEmpty);
  });

  test('JEU-19 la même partie donne toujours le même résultat', () {
    List<String> rejouer(List<Touche> Function(Partie) touches) {
      final p = partie(Mode.prise, passage: 3);
      p.rejouer(touches(p));
      return [
        for (final e in p.journal) '${e.runtimeType}',
        '${p.resultat!.score.valeur} ${p.resultat!.erreurs}',
      ];
    }

    List<Touche> fautes(Partie p) => [
      for (final (i, (ms, m)) in p.partieParfaite().indexed) (ms, i % 5 == 4 ? m + 1 : m),
    ];
    List<Touche> retard(Partie p) => p.partieParfaite(retard: 200);
    List<Touche> tropTard(Partie p) => p.partieParfaite(retard: 260);
    for (final (partie, fin) in [
      ((Partie p) => p.partieParfaite(), '100 0'),
      (fautes, '74 3'),
      (retard, '100 0'),
    ]) {
      expect(rejouer(partie).last, fin);
      expect(rejouer(partie), rejouer(partie));
    }
    expect(int.parse(rejouer(tropTard).last.split(' ').first), lessThan(80));
  });

  test('JEU-20 une prise attend la bonne note et grave à 12 notes trouvées sur 15', () {
    for (final (fautes, grave) in [(3, true), (4, false)]) {
      final p = partie(Mode.prise, passage: 2, attendre: true);
      expect(p.dits<Battement>(), isEmpty);
      final notes = ode.notesDe(ode.passages[1]).where((n) => n.main == Main.droite).toList();
      for (final (i, n) in notes.indexed) {
        // On prend tout son temps, et on se trompe deux fois de suite sur certaines notes.
        p.attendre(4000);
        if (i >= 4 && i < 4 + fautes) [90, 91].forEach(p.jouer);
        p.jouer(n.hauteur.midi);
      }
      p.attendre(6000);
      expect(p.dits<NoteRatee>(), isEmpty);
      expect((p.resultat!.justes, p.resultat!.justesPourGraver), (15 - fautes, 12));
      expect(p.resultat!.mesureQuiCoince, 6);
      final graves = p.dits<PassageGrave>();
      expect(graves, hasLength(grave ? 1 : 0));
      if (grave) expect(graves.single.prise.intensites.where((f) => f.valeur == 0), hasLength(3));
    }
  });

  test('JEU-20 une prise qui attend reprend où elle en était', () {
    final p = partie(Mode.prise, attendre: true);
    [64, 64].forEach(p.jouer);
    p.seance.pause();
    p.attendre(5000);
    p.seance.reprendre();
    expect(p.seance.attendu!.notes.single.id.valeur, 'n3');
  });

  test('JEU-16 sans attendre, apprendre avance au tempo mais ne grave rien', () {
    final p = partie(Mode.apprendre, attendre: false);
    p.rejouer(p.partieParfaite());
    expect(p.resultat!.score.valeur, 100);
    expect(p.dits<PassageGrave>(), isEmpty);
  });
}
