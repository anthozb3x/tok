import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/fonctions/morceau/morceau_etat.dart';
import 'package:tok_app/fonctions/navigation/navigation_view_model.dart';
import 'package:tok_app/fonctions/repertoire/pochettes.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Sillon;

import 'ecrans_test.dart' show disque;
import 'soutien/banc.dart';
import 'soutien/services_faux.dart';

MorceauOuvert copieDeLOde(String id, String titre) {
  final ode = lireOde();
  final m = ode.morceau;
  return MorceauOuvert(
    id: IdMorceau(id),
    dessins: ode.dessins,
    morceau: Morceau(
      titre: titre,
      compositeur: 'Anonyme',
      tempo: m.tempo,
      mesures: m.mesures,
      notes: m.notes,
    ),
  );
}

Finder pochettes = find.byType(Pochette);

void main() {
  testWidgets('REP-01 les pochettes, le titre, le compositeur et la progression', (tester) async {
    final banc = Banc(
      tester,
      morceaux: [
        lireOde(),
        for (final t in ['Prélude', 'Lune', 'Valse', 'Étude']) copieDeLOde(t.toLowerCase(), t),
      ],
    )..progression.disques[idOde] = disque({1: 96});
    await banc.monter();
    await tester.pumpAndSettle();
    expect(pochettes, findsNWidgets(5));
    expect(find.text('Ode à la joie'), findsOneWidget);
    expect(find.text('Ludwig van Beethoven. 1 passage sur 4'), findsOneWidget);
    // Seul le disque du morceau choisi dépasse de sa pochette.
    double depasse(int i) =>
        tester.getTopLeft(pochettes.at(i)).dy -
        tester.getTopLeft(find.byType(DisqueDessine).at(i)).dy;
    expect(depasse(0), 60);
    expect(depasse(1), lessThan(0));
    await banc.comparer('13-repertoire');
    await banc.etiquette('Suivant');
    await tester.pumpAndSettle();
    expect(depasse(1), 60);
    expect(find.text('Anonyme. Pas commencé'), findsOneWidget);
    await banc.touche(LogicalKeyboardKey.arrowLeft);
    await banc.etiquette('Ouvrir');
    await banc.souffler();
    expect(banc.pose.morceau.titre, 'Ode à la joie');
  });

  testWidgets('REP-03 un répertoire vide propose d’ajouter ou d’essayer l’Ode', (tester) async {
    final banc = Banc(tester, morceaux: const []);
    await banc.monter();
    await banc.souffler();
    expect(find.text('Silence radio.'), findsOneWidget);
    await banc.comparer('12-repertoire-vide');
    await tester.tap(find.byType(PochetteAAjouter));
    await banc.souffler();
    expect(find.text('Dépose ton morceau.'), findsOneWidget);
    await banc.etiquette('Au répertoire');
    await banc.etiquette('Essayer l’Ode à la joie');
    await banc.souffler();
    expect(banc.pose.morceau.titre, 'Ode à la joie');
  });

  testWidgets('REP-04 on choisit un fichier, ou on le dépose n’importe où', (tester) async {
    final banc = Banc(tester);
    await banc.monter();
    await banc.aller(const LieuImport());
    await banc.comparer('14-ajouter-un-morceau');
    await tester.tap(find.byType(CarteDeFormat).at(1));
    await banc.souffler();
    // L'utilisateur a changé d'avis : rien ne bouge.
    expect(find.text('Dépose ton morceau.'), findsOneWidget);
    banc.selecteur.reponse = '/tmp/valse.mxl';
    await banc.etiquette('Choisir un fichier');
    await banc.souffler();
    expect(banc.selecteur.extensions, containsAll(['musicxml', 'mxl', 'mid']));
    expect(find.text('Je lis.'), findsOneWidget);
    banc.morceaux.travail!.annuler();
    await banc.souffler();

    // Le dépôt marche depuis tous les écrans, même le livre.
    await banc.vm.ouvrir(idOde);
    await banc.aller(const LieuMorceau());
    final zone = tester.widget<DropTarget>(find.byType(DropTarget));
    zone.onDragDone!(
      DropDoneDetails(
        files: [DropItemFile('/tmp/valse.mid')],
        localPosition: Offset.zero,
        globalPosition: Offset.zero,
      ),
    );
    await banc.souffler();
    expect(find.text('Je lis.'), findsOneWidget);
    banc.morceaux.travail!.finir();
    await banc.souffler();
  });

  testWidgets('REP-05 l’avancement est réel, on annule ou on continue en fond', (tester) async {
    final banc = Banc(tester);
    await banc.monter();
    await banc.aller(const LieuImport());
    banc.selecteur.reponse = '/tmp/valse.mxl';
    await banc.etiquette('Choisir un fichier');
    await banc.souffler();
    banc.morceaux.travail!.avancer(5, 8);
    await banc.souffler();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('5 sur 8'), findsOneWidget);
    expect(tester.widget<PartitionQuiSeLit>(find.byType(PartitionQuiSeLit)).avancee, 0.6625);
    await banc.comparer('17-lecture-en-cours');
    await banc.etiquette('Annuler');
    await banc.souffler();
    expect(find.text('Dépose ton morceau.'), findsOneWidget);

    await banc.etiquette('Choisir un fichier');
    await banc.souffler();
    await banc.etiquette('Continuer en fond');
    expect(find.text('Répertoire'), findsWidgets);
    banc.morceaux.travail!.avancer(4, 8);
    await banc.souffler();
    expect(find.text('Je lis ton morceau, 55 %'), findsOneWidget);
    banc.morceaux.travail!.finir();
    await banc.souffler();
    await banc.souffler();
    await banc.bouton('Ton morceau est prêt');
    expect(find.text('C’est prêt.'), findsOneWidget);
  });

  testWidgets('REP-06 « C’est prêt. » montre et laisse changer le titre', (tester) async {
    final banc = Banc(tester);
    await banc.monter();
    await banc.aller(const LieuImport());
    banc.selecteur.reponse = '/tmp/valse.mxl';
    await banc.etiquette('Choisir un fichier');
    await banc.souffler();
    banc.morceaux.travail!.finir();
    await banc.souffler();
    await banc.souffler();
    for (final (nombre, mot) in [('16', 'mesures'), ('4', 'passages'), ('2', 'mains')]) {
      expect(find.text(nombre), findsOneWidget);
      expect(find.text(mot), findsOneWidget);
    }
    await banc.comparer('20-morceau-pret');
    await tester.enterText(find.byType(EditableText).first, 'Valse du dimanche');
    await tester.enterText(find.byType(EditableText).last, 'Moi');
    await banc.etiquette('Jouer le passage 1');
    await banc.souffler();
    final fiche = banc.morceaux.fiches[const IdMorceau('valse')]!;
    expect((fiche.titre, fiche.compositeur), ('Valse du dimanche', 'Moi'));
    expect(banc.pose.numero, 1);
    expect(banc.pose.phase, isA<AuLivre>());
  });

  testWidgets('REP-07 un import raté dit pourquoi et n’ajoute rien', (tester) async {
    final banc = Banc(tester);
    await banc.monter();
    await banc.aller(const LieuImport());
    for (final (fichier, raison) in [
      ('/tmp/a.pdf', RaisonEchec.formatInconnu),
      ('/tmp/a.mid', RaisonEchec.sansNote),
    ]) {
      banc.selecteur.reponse = fichier;
      await banc.etiquette('Choisir un fichier');
      await banc.souffler();
      if (raison == RaisonEchec.sansNote) banc.morceaux.travail!.finir(raison);
      await banc.souffler();
      expect(find.textContaining(raison.message), findsOneWidget);
      expect(find.textContaining('Rien n’a été ajouté'), findsOneWidget);
      expect(banc.morceaux.fiches, hasLength(1));
      await banc.etiquette('Choisir un autre fichier');
    }
  });

  testWidgets('REP-08 le même fichier propose de remplacer', (tester) async {
    final banc = Banc(tester)..progression.disques[idOde] = disque({1: 96});
    await banc.monter();
    await banc.aller(const LieuImport());
    banc.selecteur.reponse = '/tmp/ode.musicxml';
    await banc.etiquette('Choisir un fichier');
    await banc.souffler();
    expect(find.text('Tu l’as déjà.'), findsOneWidget);
    await banc.etiquette('Remplacer');
    await banc.souffler();
    expect(banc.morceaux.remplace, idOde.valeur);
    banc.morceaux.travail!.finir();
    await banc.souffler();
    await banc.souffler();
    // Les notes ont les mêmes id : la prise est toujours là.
    expect(banc.progression.disques[idOde]!.graves, 1);
  });

  testWidgets('REP-09 renommer, puis supprimer après confirmation', (tester) async {
    final banc = Banc(tester)..progression.disques[idOde] = disque({1: 96});
    await banc.ouvrirOde();
    await banc.aller(const LieuRepertoire());
    await banc.bouton('Renommer');
    await tester.enterText(find.byType(EditableText).first, 'Hymne');
    await banc.etiquette('Garder ce nom');
    await banc.souffler();
    expect(find.text('Hymne'), findsOneWidget);
    await banc.bouton('Supprimer');
    expect(find.textContaining('« Hymne »'), findsOneWidget);
    await banc.etiquette('Le garder');
    expect(banc.morceaux.fiches, hasLength(1));
    await banc.bouton('Supprimer');
    await banc.etiquette('Le supprimer');
    await banc.souffler();
    expect(find.text('Silence radio.'), findsOneWidget);
    expect(banc.progression.disques, isEmpty);
    // Il était ouvert : l'onglet Morceau ne le montre plus.
    await banc.aller(const LieuMorceau());
    expect(find.text('Rien sur le pupitre.'), findsOneWidget);
  });

  test('REP-10 une pochette ne change jamais, et toutes les formes servent', () {
    expect(pochetteDe(idOde), FormePochette.soleil);
    // Des valeurs écrites ici : si le calcul change, les pochettes des utilisateurs aussi.
    expect(pochetteDe(const IdMorceau('valse')), FormePochette.rondes);
    expect(pochetteDe(const IdMorceau('lune')), FormePochette.oeil);
    expect({for (var i = 0; i < 60; i++) pochetteDe(IdMorceau('morceau-$i'))}, hasLength(6));
  });

  testWidgets('REP-12 avec 200 morceaux, seules les pochettes visibles existent', (tester) async {
    final ode = lireOde();
    final banc = Banc(
      tester,
      morceaux: [
        for (var i = 0; i < 200; i++)
          MorceauOuvert(id: IdMorceau('m$i'), morceau: ode.morceau, dessins: ode.dessins),
      ],
    );
    await banc.monter();
    await tester.pumpAndSettle();
    expect(pochettes.evaluate().length, lessThan(12));
    final chrono = Stopwatch()..start();
    for (var i = 0; i < 40; i++) {
      await banc.touche(LogicalKeyboardKey.arrowRight);
      await tester.pump(const Duration(milliseconds: 16));
    }
    // Deux images par touche, sur une machine de test sans carte graphique.
    expect(chrono.elapsedMilliseconds / 80, lessThan(16));
    await tester.pumpAndSettle();
    expect(pochettes.evaluate().length, lessThan(12));
    await banc.touche(LogicalKeyboardKey.arrowRight);
  });
}
