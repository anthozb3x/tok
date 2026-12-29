import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/fonctions/morceau/morceau_etat.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Sillon;

import 'soutien/banc.dart';
import 'soutien/services_faux.dart';

const seconde = Duration(seconds: 1);

PianoQuiMarche piano(WidgetTester t) => t.widget(find.byType(PianoQuiMarche));
ClavierDessine clavier(WidgetTester t) => t.widget(find.byType(ClavierDessine));
PartitionDessinee partition(WidgetTester t) => t.widget(find.byType(PartitionDessinee));
Iterable<NoteQuiDescend> notes(WidgetTester t) => t.widgetList(find.byType(NoteQuiDescend));

void main() {
  testWidgets('ECR-01 le livre montre le passage, sa prise et sa partition, et se feuillette', (
    tester,
  ) async {
    final banc = Banc(tester);
    await banc.ouvrirOde();
    expect(find.text('Passage 1'), findsOneWidget);
    expect(find.text('Mesures 1 à 4\nMain droite'), findsOneWidget);
    expect(find.text('À graver'), findsOneWidget);
    expect(find.byType(DisqueDessine), findsOneWidget);
    expect(partition(tester).dessin.notes, contains('n1'));
    await banc.etiquette('Page d’après');
    // Pendant l'animation, les deux pages sont visibles.
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Passage 1'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Passage 1'), findsNothing);
    expect(find.text('Passage 2'), findsOneWidget);
    expect(partition(tester).dessin.notes, contains('n20'));
  });

  testWidgets('ECR-02 jouer la touche et cliquer l’étiquette font la même chose', (tester) async {
    final banc = Banc(tester);
    await banc.ouvrirOde();
    await banc.jouer(47);
    expect(banc.pose.numero, 2);
    await banc.jouer(40);
    expect(banc.pose.numero, 1);
    await banc.jouer(40);
    expect(banc.pose.numero, 1);
    await banc.jouer(74);
    expect(banc.pose.mains, MainsJouees.gauche);
    await banc.etiquette('Main gauche');
    expect(banc.pose.mains, MainsJouees.lesDeux);
    for (final (touche, texte, mode) in [
      (53, 'Écouter', Mode.ecouter),
      (60, 'Apprendre', Mode.apprendre),
      (67, 'Prise', Mode.prise),
    ]) {
      await banc.jouer(touche);
      expect((banc.pose.phase as EnJeu).mode, mode);
      // La touche qui lance le jeu n'est pas une fausse note.
      expect((banc.pose.phase as EnJeu).fausses, isEmpty);
      banc.vm.auLivre();
      await tester.pump();
      await banc.etiquette(texte);
      expect((banc.pose.phase as EnJeu).mode, mode);
      banc.vm.auLivre();
      await tester.pump();
    }
  });

  testWidgets('ECR-03 en écoute, les touches et la partition suivent le son', (tester) async {
    final banc = Banc(tester);
    await banc.ouvrirOde();
    await banc.etiquette('Écouter');
    expect(banc.son.joues.map((j) => j.$1), [48, 64]);
    expect(clavier(tester).etats, {64: EtatTouche.aJouer});
    expect(clavier(tester).enfoncees, contains(48));
    expect(partition(tester).pas, ['n1']);
    // À 70 %, une noire dure 857 ms.
    await banc.attendre(const Duration(milliseconds: 1750));
    expect(clavier(tester).etats, {65: EtatTouche.aJouer});
    expect(partition(tester).pas, ['n3']);
    expect(partition(tester).etats['n1'], EtatNote.jouee);
    await banc.attendre(const Duration(seconds: 13), image: 100);
    expect((banc.pose.phase as EnJeu).fini, isTrue);
    expect(banc.son.joues, hasLength(19));
    await banc.etiquette('À toi de jouer');
    expect((banc.pose.phase as EnJeu).mode, Mode.apprendre);
  });

  testWidgets('ECR-04 les notes descendent vers leur touche, puis attendent', (tester) async {
    final banc = Banc(tester);
    await banc.ouvrirOde();
    await banc.etiquette('Apprendre');
    await banc.jouer(64);
    final avant = notes(tester).first;
    expect((avant.touche, avant.aJouer), (64, true));
    expect(notes(tester).skip(1).every((n) => !n.aJouer), isTrue);
    await banc.attendre(const Duration(milliseconds: 400));
    expect(notes(tester).first.position, lessThan(avant.position));
    await banc.attendre(const Duration(seconds: 5), image: 100);
    final posee = notes(tester).first.position;
    await banc.attendre(seconde);
    expect(notes(tester).first.position, posee);
    expect(partition(tester).pas, ['n2']);
    expect(partition(tester).etats, {'n1': EtatNote.jouee});
  });

  testWidgets('ECR-15 une note touche le clavier pile quand il faut la jouer', (tester) async {
    final banc = Banc(tester);
    await banc.ouvrirOde();
    await banc.etiquette('Prise');
    double bas() => tester.getBottomLeft(find.byType(NoteQuiDescend).first).dy;
    // Le décompte dure quatre temps : 3 428 ms à 70 %.
    await banc.attendre(const Duration(milliseconds: 2571));
    final clavier = tester.getTopLeft(find.byType(ClavierDessine)).dy;
    expect(clavier - bas(), closeTo(81, 2));
    await banc.attendre(const Duration(milliseconds: 857));
    expect(clavier - bas(), closeTo(0, 2));
    await banc.jouer(64);
    expect((banc.pose.phase as EnJeu).jouees, hasLength(1));
  });

  testWidgets('JEU-20 par défaut, une prise attend et se grave en prenant son temps', (
    tester,
  ) async {
    final banc = Banc(tester, reglages: const Reglages(accueilVu: true));
    await banc.ouvrirOde();
    await banc.etiquette('Prise');
    expect((banc.pose.phase as EnJeu).decompte, isNull);
    await banc.jouerEnPrenantSonTemps(fautes: {2, 5});
    expect(find.text('87 %'), findsOneWidget);
    expect(banc.progression.disques[idOde]!.graves, 1);
  });

  testWidgets('ECR-05 le clavier zoome sur le passage et nomme les touches', (tester) async {
    final banc = Banc(tester);
    await banc.ouvrirOde();
    expect(clavier(tester).plage.nombre, 36);
    await banc.etiquette('Apprendre');
    final plage = clavier(tester).plage;
    expect(plage.nombre, 15);
    expect(plage.contient(62) && plage.contient(67), isTrue);
    expect(clavier(tester).noms[60], 'do');
    banc.vm.auLivre();
    await banc.regler(const Reglages(noms: NomDesNotes.anglais));
    await banc.etiquette('Apprendre');
    expect(clavier(tester).noms[60], 'C');
  });

  testWidgets('ECR-06 une fausse note raye la touche, fait trébucher et dit quoi chercher', (
    tester,
  ) async {
    final banc = Banc(tester);
    await banc.ouvrirOde();
    await banc.etiquette('Apprendre');
    await banc.jouer(60);
    expect(clavier(tester).etats[60], EtatTouche.fausse);
    expect(piano(tester).pose, Pose.rate);
    expect(find.text('Cherche mi.'), findsOneWidget);
    await banc.attendre(seconde);
    expect(clavier(tester).etats, {64: EtatTouche.aJouer});
    expect(find.text('Cherche mi.'), findsNothing);
    expect(piano(tester).pose, Pose.marche);
  });

  testWidgets('ECR-07 la pause règle le tempo et la main, et propose trois suites', (tester) async {
    final banc = Banc(tester);
    await banc.ouvrirOde();
    await banc.etiquette('Apprendre');
    await banc.jouer(64);
    await banc.jouer(64);
    await banc.attendre(seconde);
    await banc.bouton('Pause');
    expect(find.textContaining('Passage 1, mesure 1.'), findsOneWidget);
    await tester.tap(find.text('80 %'));
    await tester.pump();
    expect(banc.pose.vitesse.pourcent, 80);
    await banc.etiquette('Reprendre');
    expect((banc.pose.phase as EnJeu).jouees, hasLength(2));
    await banc.bouton('Pause');
    await banc.etiquette('Recommencer');
    expect((banc.pose.phase as EnJeu).jouees, isEmpty);
    await banc.bouton('Pause');
    await tester.tap(find.text('Gauche'));
    await tester.pump();
    await banc.etiquette('Reprendre');
    expect((banc.pose.phase as EnJeu).courantes.single.main, Main.gauche);
    await banc.bouton('Pause');
    await banc.etiquette('Au livre');
    expect(banc.pose.phase, isA<AuLivre>());
  });

  testWidgets('ECR-08 une prise ratée montre où ça coince et propose d’y travailler', (
    tester,
  ) async {
    final banc = Banc(tester);
    await banc.ouvrirOde(passage: 2);
    await banc.etiquette('Prise');
    await banc.jouerUnePrise(garder: (rang) => rang < 4 || rang > 7);
    expect(find.text('11 notes justes sur 15, il en faut 12. Ça coince mesure 6.'), findsOneWidget);
    expect(partition(tester).etats.values, everyElement(EtatNote.ratee));
    expect(partition(tester).etats, hasLength(4));
    expect(partition(tester).mesureSurlignee, 1);
    await banc.etiquette('Travailler la mesure 6');
    expect((banc.pose.phase as EnJeu).courantes.single.mesure, 6);
    for (final midi in [67, 65, 64, 62]) {
      await banc.jouer(midi);
    }
    await banc.attendre(const Duration(seconds: 6), image: 100);
    expect(find.text('Ça rentre.'), findsOneWidget);
    expect(banc.progression.disques, isEmpty);
    await banc.etiquette('Faire une prise');
    expect((banc.pose.phase as EnJeu).mode, Mode.prise);
  });

  testWidgets('ECR-09 une prise gravée passe en encre, trace le sillon et saute', (tester) async {
    final banc = Banc(tester);
    await banc.ouvrirOde();
    await banc.etiquette('Prise');
    await banc.jouerUnePrise();
    expect(tester.widget<EcranTok>(find.byType(EcranTok)).inverse, isTrue);
    final disque = tester.widget<DisqueDessine>(find.byType(DisqueDessine).last);
    expect((disque.trace, disque.sillons.first?.length), (true, 15));
    expect(piano(tester).pose, Pose.saut);
    expect(find.text('100 %'), findsOneWidget);
    expect(banc.progression.disques[idOde]!.graves, 1);
    await tester.pumpAndSettle();
    await banc.etiquette('Passage suivant');
    expect(banc.pose.numero, 2);
  });

  testWidgets('ECR-11 le clavier débranché met en pause, le rebrancher permet de reprendre', (
    tester,
  ) async {
    final banc = Banc(tester);
    await banc.ouvrirOde();
    banc.prise.debrancher();
    await tester.pump();
    // Au livre, rien ne s'interrompt.
    expect(banc.pose.phase, isA<AuLivre>());
    banc.prise.brancher();
    await banc.etiquette('Apprendre');
    await banc.jouer(64);
    banc.prise.debrancher();
    await tester.pump();
    expect(find.text('Ton clavier est parti.'), findsOneWidget);
    expect(clavier(tester).eteint, isTrue);
    banc.prise.brancher();
    await tester.pump();
    expect(find.text('Pause.'), findsOneWidget);
    await banc.etiquette('Reprendre');
    expect((banc.pose.phase as EnJeu).jouees, hasLength(1));
    banc.prise.debrancher();
    await tester.pump();
    await banc.etiquette('Jouer avec le clavier du PC');
    expect(banc.pose.phase, isA<EnJeu>());
  });

  testWidgets('ECR-12 Échap met en pause, les flèches tournent les pages, Tab atteint tout', (
    tester,
  ) async {
    final banc = Banc(tester);
    await banc.ouvrirOde();
    await banc.touche(LogicalKeyboardKey.arrowRight);
    await banc.touche(LogicalKeyboardKey.arrowRight);
    expect(banc.pose.numero, 3);
    await banc.touche(LogicalKeyboardKey.arrowLeft);
    expect(banc.pose.numero, 2);
    // La tabulation passe par chaque étiquette : on valide la première « Apprendre ».
    for (var i = 0; i < 30 && banc.pose.phase is AuLivre; i++) {
      await banc.touche(LogicalKeyboardKey.tab);
      final focus = FocusManager.instance.primaryFocus!.context!;
      if (find
          .descendant(of: find.byWidget(focus.widget), matching: find.text('Apprendre'))
          .evaluate()
          .isNotEmpty) {
        await banc.touche(LogicalKeyboardKey.enter);
      }
    }
    expect((banc.pose.phase as EnJeu).mode, Mode.apprendre);
    await banc.touche(LogicalKeyboardKey.escape);
    expect(banc.pose.phase, isA<EnPause>());
    await banc.touche(LogicalKeyboardKey.escape);
    expect(banc.pose.phase, isA<EnJeu>());
  });

  testWidgets('ECR-10 ECR-14 l’Ode à la joie, passage par passage, jusqu’à « Tout est gravé »', (
    tester,
  ) async {
    final banc = Banc(tester);
    await banc.ouvrirOde();
    for (var p = 1; p <= 4; p++) {
      expect(banc.pose.numero, p);
      await banc.etiquette('Prise');
      await banc.jouerUnePrise(garder: (rang) => rang != p);
      await tester.pumpAndSettle();
      if (p < 4) await banc.etiquette('Passage suivant');
    }
    expect(find.text('Tout est\ngravé.'), findsOneWidget);
    for (var p = 1; p <= 4; p++) {
      expect(find.text('Passage $p'), findsOneWidget);
    }
    // 14 notes sur 15, sauf le passage 3 : 16 sur 17.
    expect(find.text('93 %'), findsNWidgets(3));
    expect(find.text('94 %'), findsOneWidget);
    expect(banc.progression.disques[idOde]!.complet, isTrue);
    final disque = tester.widget<DisqueDessine>(find.byType(DisqueDessine));
    expect(disque.sillons.nonNulls, hasLength(4));

    // « Réécouter mes prises » joue tout le morceau à la suite.
    banc.son.joues.clear();
    await banc.etiquette('Réécouter mes prises');
    await banc.attendre(const Duration(seconds: 58), image: 100);
    expect(banc.pose.numero, 4);
    expect(banc.son.joues, hasLength(81));
  });

  testWidgets('ECR-07 changer d’onglet en plein jeu met en pause', (tester) async {
    final banc = Banc(tester);
    await banc.ouvrirOde();
    await banc.etiquette('Apprendre');
    await banc.jouer(64);
    await banc.attendre(seconde);
    await banc.jouer(64);
    await banc.bouton('Progrès');
    await banc.bouton('Morceau');
    expect(find.text('Pause.'), findsOneWidget);
    expect(banc.progression.tempsDeJeu.jours.values.single, greaterThan(Duration.zero));
  });

  testWidgets('ECR-03 un morceau MIDI se joue sans partition', (tester) async {
    final banc = Banc(tester, morceaux: [lireOde(dessins: false)]);
    await banc.ouvrirOde();
    expect(find.textContaining('fichier MIDI'), findsOneWidget);
    await banc.etiquette('Apprendre');
    expect(notes(tester), isNotEmpty);
  });
}
