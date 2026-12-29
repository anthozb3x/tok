import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/fonctions/navigation/navigation_view_model.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Sillon;

import 'ecrans_test.dart' show disque;
import 'repertoire_test.dart' show copieDeLOde;
import 'soutien/banc.dart';
import 'soutien/services_faux.dart';

void main() {
  testWidgets('PRO-01 une prise gravée se garde aussitôt', (tester) async {
    final banc = Banc(tester);
    await banc.ouvrirOde();
    await banc.etiquette('Prise');
    await banc.jouerUnePrise();
    final garde = banc.progression.disques[idOde]!.sillons[1]!;
    expect((garde.prise.score.valeur, garde.prise.mains), (100, MainsJouees.droite));
    expect(garde.prise.intensites, hasLength(15));
    expect(garde.date, banc.calendrier.aujourdhui);
  });

  testWidgets('PRO-02 la meilleure prise reste, et l’app le dit', (tester) async {
    final banc = Banc(tester)..progression.disques[idOde] = disque({1: 96, 2: 90});
    await banc.ouvrirOde(passage: 1);
    await banc.etiquette('Prise');
    await banc.jouerUnePrise(garder: (rang) => rang > 1);
    expect(find.text('87 % cette fois. Ta meilleure prise reste : 96 %.'), findsOneWidget);
    expect(banc.progression.disques[idOde]!.prise(1)!.score.valeur, 96);
  });

  testWidgets('PRO-04 un fichier abîmé est annoncé', (tester) async {
    final banc = Banc(tester)..progression.abimes = ['/x.abime'];
    await banc.monter();
    await banc.souffler();
    await banc.bouton('Un fichier était illisible');
    await banc.souffler();
    expect(find.textContaining('Je l’ai gardé de côté'), findsOneWidget);
  });

  testWidgets('PRO-06 écouter et jouer comptent, le livre et la pause non', (tester) async {
    final banc = Banc(tester);
    int secondes() => banc.progression.tempsDeJeu.jours.values.fold(0, (s, d) => s + d.inSeconds);
    await banc.ouvrirOde();
    await banc.attendre(const Duration(seconds: 40), image: 1000);
    expect(secondes(), 0);
    await banc.etiquette('Écouter');
    await banc.attendre(const Duration(seconds: 10), image: 100);
    await banc.touche(LogicalKeyboardKey.escape);
    expect(secondes(), inInclusiveRange(9, 11));
    await banc.etiquette('Apprendre');
    await banc.jouer(64);
    await banc.attendre(const Duration(seconds: 2), image: 100);
    await banc.jouer(64);
    await banc.bouton('Pause');
    await banc.attendre(const Duration(minutes: 5), image: 10000);
    await banc.etiquette('Au livre');
    expect(secondes(), inInclusiveRange(11, 14));
  });

  testWidgets('PRO-07 l’écran Progrès montre les passages, la semaine et les morceaux', (
    tester,
  ) async {
    final banc = Banc(
      tester,
      morceaux: [lireOde(), copieDeLOde('lune', 'Clair de lune'), copieDeLOde('bach', 'Prélude')],
    );
    banc.progression
      ..disques[idOde] = disque({1: 96})
      ..disques[const IdMorceau('bach')] = disque({1: 90, 2: 91, 3: 92, 4: 93})
      ..dernier = idOde;
    for (final (jour, minutes) in [(23, 20), (25, 35), (26, 15), (28, 50), (29, 10)]) {
      banc.progression.tempsDeJeu = banc.progression.tempsDeJeu.ajouter(
        DateTime(2026, 12, jour),
        Duration(minutes: minutes),
      );
    }
    await banc.monter();
    await banc.bouton('Progrès');
    await banc.souffler();
    expect(find.text('5 passages gravés'), findsOneWidget);
    expect(find.text('2 h 10 au piano'), findsOneWidget);
    // Le 29 décembre 2026 est un mardi.
    final jours = tester.widget<SemaineAuPiano>(find.byType(SemaineAuPiano)).jours;
    expect(jours.last, (nom: 'mar.', minutes: 10, temps: '10 min'));
    expect(jours.first, (nom: 'mer.', minutes: 20, temps: '20 min'));
    expect(find.text('1 passage sur 4, meilleure prise 96 %'), findsOneWidget);
    expect(find.text('4 passages sur 4, en entier'), findsOneWidget);
    expect(find.text('Pas commencé'), findsOneWidget);
    await banc.comparer('22-progres');
  });

  testWidgets('PRO-08 « Reprendre » ouvre le dernier morceau au premier passage non gravé', (
    tester,
  ) async {
    final banc = Banc(tester)
      ..progression.disques[idOde] = disque({1: 96, 3: 90})
      ..progression.dernier = idOde;
    await banc.monter();
    await banc.aller(const LieuProgres());
    await banc.etiquette('Reprendre « Ode à la joie »');
    await banc.souffler();
    expect((banc.pose.pupitre.ouvert.id, banc.pose.numero), (idOde, 2));
  });

  testWidgets('PRO-09 sans donnée, l’écran invite à jouer', (tester) async {
    final banc = Banc(tester);
    await banc.monter();
    await banc.aller(const LieuProgres());
    expect(find.textContaining('Grave un premier passage'), findsOneWidget);
    await banc.comparer('22-progres-vide');
    await banc.etiquette('Jouer un premier passage');
    await banc.souffler();
    expect(banc.pose.numero, 1);
  });
}
