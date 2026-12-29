import 'package:test/test.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../jeu/parties.dart';

Prise prise(int passage, int score, {int notes = 15}) => Prise(
  passage: passage,
  score: Score(score),
  mains: MainsJouees.droite,
  vitesse: Vitesse.depart,
  intensites: [for (var i = 0; i < notes; i++) Force(i / 15)],
);

void main() {
  final date = DateTime(2026, 12, 29, 21);

  test('PRO-02 une prise égale ou meilleure remplace, une moins bonne non', () {
    final depart = Disque(4).graver(prise(1, 90), date).disque;
    final egale = depart.graver(prise(1, 90), date.add(const Duration(days: 1)));
    expect(egale.meilleure, isNull);
    expect(egale.disque.sillons[1]!.date.day, 30);
    final moins = depart.graver(prise(1, 85), date);
    expect(moins.meilleure!.score.valeur, 90);
    expect(identical(moins.disque, depart), isTrue);
    expect(() => depart.graver(prise(1, 79), date), throwsArgumentError);
  });

  test('PRO-08 le prochain passage est le premier non gravé', () {
    var disque = Disque(3);
    expect(disque.prochain, 1);
    disque = disque.graver(prise(1, 90), date).disque.graver(prise(3, 95), date).disque;
    expect(disque.prochain, 2);
    expect((disque.graves, disque.complet, disque.meilleurScore!.valeur), (2, false, 95));
    disque = disque.graver(prise(2, 80), date).disque;
    expect((disque.prochain, disque.complet), (1, true));
    // Un morceau devenu plus court perd les passages en trop.
    expect(disque.avecPassages(2).graves, 2);
    expect(disque.avecPassages(3, effaces: {1}).prochain, 1);
  });

  test('PRO-01 les intensités d’une prise retrouvent leurs notes', () {
    final ode = lireOde();
    final disque = Disque(4).graver(prise(1, 90), date).disque;
    final forces = disque.forces(ode, 1);
    // La première note a une force nulle : elle était ratée.
    expect(forces, hasLength(14));
    expect(forces[IdNote('n2')]!.valeur, closeTo(1 / 15, 1e-9));
    expect(disque.forces(ode, 2), isEmpty);
    final change = Disque(4).graver(prise(1, 90, notes: 3), date).disque;
    expect(change.forces(ode, 1), isEmpty);
  });

  test('PRO-06 le temps ne compte pas l’inactivité', () {
    final horloge = HorlogeFausse();
    final compteur = CompteurDeJeu(horloge)..signe();
    for (var i = 0; i < 10; i++) {
      horloge.avancer(2000);
      compteur.signe();
    }
    // Une heure de pause devant l'écran compte trente secondes au plus.
    horloge.avancer(3600 * 1000);
    compteur.signe();
    expect(compteur.arreter(), const Duration(seconds: 50));
    horloge.avancer(3600 * 1000);
    expect(compteur.arreter(), Duration.zero);
  });

  test('PRO-07 la semaine montre les sept derniers jours', () {
    final temps = const TempsDeJeu()
        .ajouter(date, const Duration(minutes: 5))
        .ajouter(date, const Duration(minutes: 5))
        .ajouter(DateTime(2026, 12, 23), const Duration(minutes: 1))
        .ajouter(DateTime(2026, 12, 22), const Duration(minutes: 9));
    final semaine = temps.semaine(date);
    expect(semaine.first.$1, DateTime(2026, 12, 23));
    expect(semaine.map((j) => j.$2.inMinutes), [1, 0, 0, 0, 0, 0, 10]);
  });
}
