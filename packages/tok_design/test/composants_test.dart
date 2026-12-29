import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_design/src/commandes/actionnable.dart';
import 'package:tok_design/src/clavier/touche_dessinee.dart';
import 'package:tok_design/tok_design.dart';

import 'galerie/preparation.dart';

Pose pose(WidgetTester tester) => tester.widget<PoseDessinee>(find.byType(PoseDessinee)).pose;

ToucheDessinee touche(WidgetTester tester, int midi) => tester.widget<ToucheDessinee>(
  find.descendant(of: find.byKey(ValueKey(midi)), matching: find.byType(ToucheDessinee)),
);

void main() {
  testWidgets('DES-03 le piano change de pied à chaque temps', (tester) async {
    await tester.pumpWidget(cadre(const PianoQuiMarche(pose: Pose.marche, tempo: 120)));
    expect(pose(tester), Pose.marche);
    await tester.pump(const Duration(milliseconds: 501));
    expect(pose(tester), Pose.pas);
    await tester.pump(const Duration(milliseconds: 500));
    expect(pose(tester), Pose.marche);
    for (final p in Pose.values) {
      await tester.pumpWidget(cadre(PianoQuiMarche(pose: p)));
      expect(pose(tester), p);
    }
  });

  testWidgets('DES-04 avec moins d’animations, le piano reste assis', (tester) async {
    for (final p in Pose.values) {
      await tester.pumpWidget(cadre(PianoQuiMarche(pose: p), immobile: true));
      await tester.pump(const Duration(seconds: 2));
      expect(pose(tester), Pose.attend);
    }
  });

  testWidgets('DES-05 le clavier montre chaque état, un nom, et se joue à la souris', (
    tester,
  ) async {
    regler(tester, const Size(1440, 300));
    final evenements = <String>[];
    await tester.pumpWidget(
      cadre(
        ClavierDessine(
          etats: const {64: EtatTouche.aJouer, 66: EtatTouche.fausse},
          enfoncees: const {48},
          noms: const {60: 'do'},
          onAppui: (m) => evenements.add('+$m'),
          onRelache: (m) => evenements.add('-$m'),
        ),
      ),
    );
    expect(find.byType(ToucheDessinee), findsNWidgets(61));
    expect(touche(tester, 64).etat, EtatTouche.aJouer);
    expect(touche(tester, 66).etat, EtatTouche.fausse);
    expect(touche(tester, 48).enfoncee, isTrue);
    expect(touche(tester, 50).etat, EtatTouche.normale);
    expect(find.text('do'), findsOneWidget);
    await tester.tapAt(tester.getCenter(find.byKey(const ValueKey(61))));
    expect(evenements, ['+61', '-61']);

    await tester.pumpWidget(cadre(const ClavierDessine(eteint: true)));
    expect(touche(tester, 60).etat, EtatTouche.eteinte);
  });

  testWidgets('DES-06 le clavier zoome avec une transition', (tester) async {
    regler(tester, const Size(1440, 300));
    double largeur() => tester.getSize(find.byKey(const ValueKey(60))).width;
    await tester.pumpWidget(cadre(const ClavierDessine()));
    expect(largeur(), 40);
    await tester.pumpWidget(cadre(ClavierDessine(plage: PlageDeTouches.autour([60, 64]))));
    await tester.pump(const Duration(milliseconds: 450));
    expect(largeur(), inExclusiveRange(40, 96));
    await tester.pumpAndSettle();
    expect(largeur(), 96);
  });

  testWidgets('DES-07 une étiquette est centrée sur sa touche, et la touche la déclenche', (
    tester,
  ) async {
    regler(tester, const Size(1440, 900));
    final appuis = StreamController<int>.broadcast();
    addTearDown(appuis.close);
    final actions = <String>[];
    Etiquette etiquette(int touche, String texte, {bool principale = false}) => Etiquette(
      touche: touche,
      texte: texte,
      principale: principale,
      action: () => actions.add(texte),
    );
    await tester.pumpWidget(
      cadre(
        Ambiance(
          appuis: appuis.stream,
          child: EcranTok(
            titre: 'Essai',
            etiquettes: [
              etiquette(60, 'Apprendre', principale: true),
              etiquette(74, 'Main droite'),
            ],
          ),
        ),
      ),
    );
    final bouton = find.widgetWithText(BoutonTok, 'Apprendre');
    expect(tester.getCenter(bouton).dx, closeTo(14.5 * 40, 1));
    expect(tester.widget<BoutonTok>(bouton).style, StyleBouton.plein);
    expect(tester.getBottomLeft(bouton).dy, lessThan(900 - 196));
    await tester.tap(bouton);
    appuis.add(74);
    appuis.add(75);
    await tester.pump();
    expect(actions, ['Apprendre', 'Main droite']);
  });

  testWidgets('DES-08 le disque a un emplacement par passage et une trace par prise', (
    tester,
  ) async {
    await tester.pumpWidget(
      cadre(
        const DisqueDessine(
          sillons: [
            [0.2, 0.9],
            null,
            null,
          ],
        ),
      ),
    );
    final dessin = find.descendant(
      of: find.byType(DisqueDessine),
      matching: find.byType(CustomPaint),
    );
    // Le disque, 4 cercles pour 3 emplacements, une étiquette, et un seul tracé.
    final cercles = paints;
    for (var i = 0; i < 5; i++) {
      cercles.circle();
    }
    expect(
      dessin,
      cercles
        ..path()
        ..circle(),
    );
    expect(find.bySemanticsLabel('Disque, 1 passage gravé sur 3'), findsOneWidget);
  });

  testWidgets('DES-09 les commandes se pilotent au clavier et montrent le focus', (tester) async {
    regler(tester, const Size(1000, 900));
    var clics = 0;
    bool actif = false;
    int choix = 0;
    double valeur = 0.5;
    var texte = 'Do';
    await tester.pumpWidget(
      cadre(
        StatefulBuilder(
          builder: (_, setState) => Column(
            children: [
              BoutonTok('Bouton', action: () => clics++),
              Interrupteur(nom: 'Son', actif: actif, onChange: (v) => setState(() => actif = v)),
              ChoixSegmente(
                nom: 'Main',
                choix: const ['Droite', 'Gauche'],
                actif: choix,
                onChoix: (i) => setState(() => choix = i),
              ),
              CurseurTok(
                nom: 'Volume',
                valeur: valeur,
                onChange: (v) => setState(() => valeur = v),
              ),
              ChampTexte(libelle: 'Titre', valeur: texte, onChange: (t) => texte = t),
              const CarteTok(contenu: TexteTok('Carte')),
            ],
          ),
        ),
      ),
    );
    Future<void> taper(LogicalKeyboardKey t) async {
      await tester.sendKeyEvent(t);
      await tester.pump();
    }

    void contourVisible() => expect(
      tester.widgetList<ContourDeFocus>(find.byType(ContourDeFocus)).where((c) => c.visible),
      hasLength(1),
    );

    await taper(LogicalKeyboardKey.tab);
    contourVisible();
    await taper(LogicalKeyboardKey.enter);
    expect(clics, 1);
    await taper(LogicalKeyboardKey.tab);
    contourVisible();
    await taper(LogicalKeyboardKey.space);
    expect(actif, isTrue);
    await taper(LogicalKeyboardKey.tab);
    await taper(LogicalKeyboardKey.arrowRight);
    expect(choix, 1);
    await taper(LogicalKeyboardKey.tab);
    await taper(LogicalKeyboardKey.tab);
    contourVisible();
    await taper(LogicalKeyboardKey.arrowRight);
    expect(valeur, closeTo(0.55, 0.001));
    await taper(LogicalKeyboardKey.tab);
    contourVisible();
    await tester.enterText(find.byType(EditableText), 'Valse');
    expect(texte, 'Valse');
    expect(find.byType(CarteTok), findsOneWidget);
  });

  testWidgets('DES-13 un écran vide tient en quelques lignes et pose tout le cadre', (
    tester,
  ) async {
    regler(tester, const Size(1440, 900));
    await tester.pumpWidget(cadre(const EcranTok(titre: 'Vide', piano: PianoQuiMarche())));
    expect(find.byType(EnteteTok), findsOneWidget);
    expect(find.byType(PianoQuiMarche), findsOneWidget);
    final clavier = tester.getRect(find.byType(ClavierDessine));
    expect(clavier, const Rect.fromLTRB(0, 704, 1440, 900));
    expect(find.bySemanticsLabel('Vide'), findsOneWidget);
  });

  testWidgets('DES-13 la page du livre tourne, puis se pose', (tester) async {
    regler(tester, const Size(1000, 400));
    Widget livre(int n) =>
        cadre(LivreOuvert(numero: n, gauche: TexteTok('gauche $n'), droite: TexteTok('droite $n')));
    await tester.pumpWidget(livre(1));
    await tester.pumpWidget(livre(2));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('gauche 1'), findsOneWidget);
    expect(find.text('droite 2'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('gauche 1'), findsNothing);
    expect(find.text('gauche 2'), findsOneWidget);
  });
}
