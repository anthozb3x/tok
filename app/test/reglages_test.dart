import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/fonctions/morceau/morceau_etat.dart';
import 'package:tok_app/fonctions/navigation/navigation_view_model.dart';
import 'package:tok_app/fonctions/reglages/reglages_view_model.dart';
import 'package:tok_app/version.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Sillon;
import 'package:tok_infra/tok_infra.dart';

import 'soutien/banc.dart';

Finder interrupteur(String nom) => find.byWidgetPredicate((w) => w is Interrupteur && w.nom == nom);

void main() {
  const neuf = Reglages();

  testWidgets('REG-01 le premier lancement : bienvenue, brancher, régler, répertoire', (
    tester,
  ) async {
    final banc = Banc(tester, reglages: neuf);
    await banc.monter();
    expect(find.text('Apprends un vrai morceau.'), findsOneWidget);
    await banc.comparer('01-bienvenue');
    banc.prise.debrancher();
    await banc.etiquette('Commencer');
    expect(find.text('Branche ton piano.'), findsOneWidget);
    await banc.comparer('02-brancher-le-clavier');
    // Rien à régler tant que rien n'est branché.
    await banc.etiquette('C’est branché');
    expect(find.text('Branche ton piano.'), findsOneWidget);
    banc.prise.brancher();
    await tester.pump();
    expect(find.text('Clavier A est prêt.'), findsOneWidget);
    await banc.etiquette('C’est branché');
    await banc.jouer(36);
    expect(find.text('Et la plus aiguë ?'), findsOneWidget);
    await banc.comparer('03-regler-le-clavier');
    await banc.jouer(96);
    expect(find.text('Répertoire'), findsWidgets);
    expect(banc.depotReglages.gardes.accueilVu, isTrue);
  });

  testWidgets('REG-01 chaque étape peut être passée', (tester) async {
    for (final chemin in [
      ['Aller au répertoire'],
      ['Commencer', 'Jouer sans clavier'],
      ['Commencer', 'C’est branché', 'Passer le réglage'],
    ]) {
      final banc = Banc(tester, reglages: neuf);
      await banc.monter();
      for (final etiquette in chemin) {
        await banc.etiquette(etiquette);
      }
      expect(banc.depotReglages.gardes.accueilVu, isTrue);
      expect(banc.depotReglages.gardes.etendue, EtendueClavier.complete);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('REG-02 deux touches donnent l’étendue, et l’app n’en montre pas plus', (
    tester,
  ) async {
    final banc = Banc(tester);
    await banc.monter();
    await banc.aller(const LieuReglages());
    await banc.bouton('Refaire le réglage');
    await banc.jouer(48);
    await banc.jouer(50);
    expect(find.textContaining('trop près'), findsOneWidget);
    await banc.jouer(84);
    // Refait depuis les réglages, on y revient.
    expect(find.text('37, du do grave au do aigu'), findsOneWidget);
    await tester.pumpAndSettle();
    final plage = tester.widget<ClavierDessine>(find.byType(ClavierDessine)).plage;
    expect((plage.premiere, plage.derniere), (48, 84));
  });

  testWidgets('REG-03 un passage hors du clavier est annoncé avant de jouer', (tester) async {
    final banc = Banc(
      tester,
      reglages: Reglages(accueilVu: true, etendue: EtendueClavier(Hauteur(65), Hauteur(96))),
    );
    await banc.ouvrirOde();
    expect(find.textContaining('Ton clavier est trop court'), findsOneWidget);
    await banc.regler(const Reglages(accueilVu: true));
    expect(find.textContaining('Ton clavier est trop court'), findsNothing);
  });

  testWidgets('REG-04 les réglages du clavier', (tester) async {
    final banc = Banc(tester);
    await banc.monter();
    banc.prise.claviers = const [ClavierMidi('a', 'Clavier A'), ClavierMidi('b', 'Clavier B')];
    await tester.tap(find.bySemanticsLabel('Réglages'));
    await tester.pump();
    await banc.comparer('23-reglages-clavier');
    banc.prise.brancher();
    banc.prise.claviers = const [ClavierMidi('a', 'Clavier A'), ClavierMidi('b', 'Clavier B')];
    await tester.tap(interrupteur('Clavier du PC'));
    await tester.pump();
    expect(banc.clavierDuPc.actif, isFalse);
    await banc.bouton('Mesurer');
    expect(find.textContaining('Joue une touche.'), findsOneWidget);
    await banc.jouer(60);
    expect(find.text('6 ms dans Tok, avant ta carte son'), findsOneWidget);
    await banc.bouton('Changer');
    expect(find.text('Branche ton piano.'), findsNothing);
  });

  testWidgets('REG-05 les réglages du son', (tester) async {
    final banc = Banc(tester);
    await banc.monter();
    await banc.aller(const LieuReglages(PageDeReglages.son));
    await banc.comparer('24-reglages-son');
    await tester.tap(find.text('Mon piano'));
    await tester.pump();
    final curseur = find.byType(CurseurTok);
    await tester.tapAt(tester.getTopLeft(curseur) + const Offset(17, 17));
    await tester.tap(interrupteur('Métronome'));
    await tester.pump();
    await banc.bouton('Celle du système');
    expect(find.text('Haut-parleurs'), findsOneWidget);
    expect((banc.son.volume, banc.son.sortie), (0, 'Haut-parleurs'));
    final gardes = banc.depotReglages.gardes;
    expect((gardes.sonDeTok, gardes.volume, gardes.metronome), (false, 0, true));
    // « Mon piano » : Tok ne joue plus les notes de l'utilisateur.
    expect(banc.conteneur.read(reglagesProvider).sonDeTok, isFalse);
    // Le métronome s'entend dès la prochaine écoute.
    await banc.ouvrirSansRemonter();
    await banc.etiquette('Écouter');
    await banc.attendre(const Duration(milliseconds: 900));
    expect(banc.son.clics, [true, false]);
  });

  testWidgets('REG-05 une panne du son est expliquée', (tester) async {
    final banc = Banc(tester)..son.etat = EtatSon.sansSortie;
    await banc.monter();
    await banc.souffler();
    await banc.bouton('Pas de son. Pourquoi ?');
    await banc.souffler();
    expect(find.text(EtatSon.sansSortie.message), findsOneWidget);
  });

  testWidgets('REG-06 les réglages du jeu', (tester) async {
    final banc = Banc(tester, reglages: const Reglages(accueilVu: true));
    await banc.monter();
    await banc.aller(const LieuReglages(PageDeReglages.jeu));
    await banc.comparer('25-reglages-jeu');
    await tester.tap(find.text('C D E'));
    await tester.tap(find.text('100 %'));
    await tester.tap(interrupteur('Décompte'));
    await tester.tap(interrupteur('M’attendre'));
    await tester.tap(interrupteur('Prise au tempo'));
    await tester.pump();
    await banc.ouvrirSansRemonter();
    expect(banc.pose.vitesse.pourcent, 100);
    await banc.etiquette('Prise');
    // Sans décompte, la première note est là tout de suite.
    expect(banc.vm.position, 0);
    banc.vm.auLivre();
    await tester.pump();
    await banc.etiquette('Apprendre');
    expect(find.text('E'), findsWidgets);
    await banc.attendre(const Duration(seconds: 2), image: 100);
    expect((banc.pose.phase as EnJeu).ratees, isNotEmpty);
  });

  testWidgets('REG-07 à propos : version, code, données, crédits et licences', (tester) async {
    final banc = Banc(tester);
    await banc.monter();
    await banc.aller(const LieuReglages(PageDeReglages.aPropos));
    await banc.comparer('26-reglages-a-propos');
    expect(find.textContaining('Version $versionDeTok.'), findsOneWidget);
    expect(File('pubspec.yaml').readAsStringSync(), contains('version: $versionDeTok.'));
    await banc.bouton('Voir le code');
    await banc.bouton('Ouvrir le dossier');
    expect(banc.ouvreur.ouverts, [adresseDuCode, '/donnees']);
    for (final credit in ['Alexander Holm', 'Verovio']) {
      expect(find.textContaining(credit), findsOneWidget);
    }
    await banc.bouton('Tout lire');
    expect(find.text('Merci à eux.'), findsOneWidget);
    await banc.touche(LogicalKeyboardKey.escape);
    expect(find.text('Tes données'), findsOneWidget);
  });

  test('REG-08 les réglages restent après un redémarrage', () async {
    final tmp = Directory.systemTemp.createTempSync('tok');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final chemin = '${tmp.path}/reglages.json';
    await DepotReglagesFichier(chemin).garder(
      Reglages(
        clavier: 'b',
        etendue: EtendueClavier(Hauteur(21), Hauteur(108)),
        clavierDuPc: false,
        sonDeTok: false,
        volume: 0.3,
        metronome: true,
        sortie: 'Casque',
        noms: NomDesNotes.aucun,
        tempoDeDepart: Vitesse(100),
        decompte: false,
        attendre: false,
        priseAuTempo: true,
        moinsDAnimations: false,
        accueilVu: true,
      ),
    );
    final r = await DepotReglagesFichier(chemin).lire();
    expect((r.clavier, r.etendue.touches, r.clavierDuPc, r.sonDeTok), ('b', 88, false, false));
    expect((r.volume, r.metronome, r.sortie, r.noms), (0.3, true, 'Casque', NomDesNotes.aucun));
    expect((r.tempoDeDepart.pourcent, r.decompte, r.attendre), (100, false, false));
    expect((r.moinsDAnimations, r.accueilVu, r.priseAuTempo), (false, true, true));
  });

  testWidgets('REG-09 « moins d’animations » suit le système jusqu’à un choix', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final banc = Banc(tester);
    await banc.monter();
    await banc.aller(const LieuReglages(PageDeReglages.jeu));
    bool actif() => tester.widget<Interrupteur>(interrupteur('Moins d’animations')).actif;
    expect(actif(), isTrue);
    expect(banc.depotReglages.gardes.moinsDAnimations, isNull);
    await tester.tap(interrupteur('Moins d’animations'));
    await tester.pump();
    expect(actif(), isFalse);
    expect(banc.depotReglages.gardes.moinsDAnimations, isFalse);
  });
}
