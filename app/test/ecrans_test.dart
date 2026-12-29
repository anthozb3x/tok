import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domaine/tok_domaine.dart';

import 'soutien/banc.dart';
import 'soutien/services_faux.dart';

/// Un disque où les passages donnés sont gravés.
Disque disque(Map<int, int> scores) => Disque(4, {
  for (final MapEntry(key: p, value: score) in scores.entries)
    p: Sillon(
      Prise(
        passage: p,
        score: Score(score),
        mains: MainsJouees.droite,
        vitesse: Vitesse.depart,
        intensites: [for (var i = 0; i < 15; i++) Force(((i * 7 + p * 5) % 10) / 10)],
      ),
      DateTime(2026, 12, 28),
    ),
});

void main() {
  const seconde = Duration(seconds: 1);

  group('ECR-13 les écrans correspondent à leur image :', () {
    testWidgets('04 le livre', (tester) async {
      final banc = Banc(tester)..progression.disques[idOde] = disque({1: 96});
      await banc.ouvrirOde();
      await banc.comparer('04-le-livre');
    });

    testWidgets('05 écouter', (tester) async {
      final banc = Banc(tester);
      await banc.ouvrirOde(passage: 2);
      await banc.etiquette('Écouter');
      await banc.attendre(const Duration(milliseconds: 4500));
      await banc.comparer('05-ecouter');
    });

    testWidgets('06 en jeu', (tester) async {
      final banc = Banc(tester);
      await banc.ouvrirOde(passage: 2);
      await banc.etiquette('Apprendre');
      for (final midi in [64, 64, 65, 67, 67]) {
        await banc.jouer(midi);
      }
      await banc.attendre(const Duration(milliseconds: 1500));
      await banc.comparer('06-en-jeu');
      await banc.jouer(60);
      await banc.attendre(const Duration(milliseconds: 200));
      await banc.comparer('06-fausse-note');
      await banc.attendre(seconde);
      await banc.bouton('Pause');
      await tester.pumpAndSettle();
      await banc.comparer('07-pause');
      await banc.etiquette('Reprendre');
      banc.prise.debrancher();
      await tester.pumpAndSettle();
      await banc.comparer('08-clavier-debranche');
    });

    testWidgets('09 prise ratée, 10 prise gravée', (tester) async {
      final banc = Banc(tester)..progression.disques[idOde] = disque({1: 96});
      await banc.ouvrirOde(passage: 2);
      await banc.etiquette('Prise');
      await banc.jouerUnePrise(garder: (rang) => rang < 4 || rang > 7);
      await tester.pump(seconde);
      await banc.comparer('09-prise-ratee');
      await banc.etiquette('Tout reprendre');
      await banc.jouerUnePrise(garder: (rang) => rang != 3);
      await tester.pumpAndSettle();
      await banc.comparer('10-prise-gravee');
    });

    testWidgets('11 tout est gravé', (tester) async {
      final banc = Banc(tester)..progression.disques[idOde] = disque({1: 96, 2: 94, 3: 91});
      await banc.ouvrirOde();
      await banc.etiquette('Prise');
      await banc.jouerUnePrise();
      await tester.pumpAndSettle();
      await banc.comparer('11-morceau-fini');
    });
  });
}
