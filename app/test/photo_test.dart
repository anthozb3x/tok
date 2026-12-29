import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/fonctions/controle/controle_view_model.dart';
import 'package:tok_app/fonctions/navigation/navigation_view_model.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Sillon;

import 'soutien/banc.dart';

Future<void> deposer(Banc banc, List<String> fichiers) async {
  banc.tester.widget<DropTarget>(find.byType(DropTarget)).onDragDone!(
    DropDoneDetails(
      files: [for (final f in fichiers) DropItemFile(f)],
      localPosition: Offset.zero,
      globalPosition: Offset.zero,
    ),
  );
  await banc.souffler();
}

List<String> pages(WidgetTester tester) => [
  for (final p in tester.widget<RangeeDePages>(find.byType(RangeeDePages)).pages) p.image,
];

void main() {
  testWidgets('PHO-01 le module annonce sa taille et demande avant de se télécharger', (
    tester,
  ) async {
    final banc = Banc(tester)..module.installe = false;
    await banc.monter();
    await banc.aller(const LieuImport());
    await tester.tap(find.byType(CarteDeFormat).last);
    await banc.souffler();
    expect(find.text('Il me faut des lunettes.'), findsOneWidget);
    expect(banc.module.demandes, 0);
    await banc.comparer('15-telecharger-le-module-photo');
    await banc.etiquette('Télécharger, 355 Mo');
    banc.module.avancer(0.4);
    await tester.pump();
    expect(find.textContaining('40 % de 355 Mo'), findsOneWidget);
    banc.module.finir(EchecTelechargement.reseau);
    await banc.souffler();
    expect(find.text(EchecTelechargement.reseau.message), findsOneWidget);
    await banc.etiquette('Télécharger, 355 Mo');
    await banc.etiquette('Annuler');
    await banc.souffler();
    expect(find.text('Dépose ton morceau.'), findsOneWidget);
    await tester.tap(find.byType(CarteDeFormat).last);
    await banc.souffler();
    await banc.etiquette('Télécharger, 355 Mo');
    banc.module.finir();
    await banc.souffler();
    expect(find.text('Montre-moi ta feuille.'), findsOneWidget);
  });

  testWidgets('PHO-01 un module pas encore publié se dit, sans bouton', (tester) async {
    final banc = Banc(tester)
      ..module.installe = false
      ..module.publie = false;
    await banc.monter();
    await deposer(banc, ['/p1.jpg']);
    expect(find.textContaining('n’est pas encore publié'), findsOneWidget);
    expect(find.textContaining('Télécharger'), findsNothing);
  });

  testWidgets('PHO-03 on ajoute, on range et on remplace des pages', (tester) async {
    final banc = Banc(tester);
    await banc.monter();
    await deposer(banc, ['/p1.jpg', '/notes.txt', '/p2.PNG', '/p3-sombre.jpeg']);
    expect(pages(tester), ['/p1.jpg', '/p2.PNG', '/p3-sombre.jpeg']);
    await banc.comparer('16-ranger-les-pages');

    // À la souris : la page 1 glisse sur la page 2.
    final de = tester.getCenter(find.text('Page 1'));
    await tester.dragFrom(de, tester.getCenter(find.text('Page 2')) - de);
    await tester.pumpAndSettle();
    expect(pages(tester).take(2), ['/p2.PNG', '/p1.jpg']);
    // Au clavier : les flèches déplacent la page qui a le focus.
    Focus.of(tester.element(find.text('Page 1'))).requestFocus();
    await tester.pump();
    await banc.touche(LogicalKeyboardKey.arrowRight);
    expect(pages(tester).take(2), ['/p1.jpg', '/p2.PNG']);

    banc.selecteur.reponse = '/p3.jpg';
    await banc.etiquette('Refaire la page 3');
    await banc.souffler();
    banc.selecteur.reponse = '/p4.jpg';
    await banc.etiquette('Ajouter une page');
    await banc.souffler();
    expect(pages(tester), ['/p1.jpg', '/p2.PNG', '/p3.jpg', '/p4.jpg']);
    await tester.tap(find.widgetWithText(BoutonTok, 'Retirer').last);
    await tester.pump();
    await banc.etiquette('Lire les pages');
    await banc.souffler();
    expect(banc.morceaux.photosLues, ['/p1.jpg', '/p2.PNG', '/p3.jpg']);
    banc.morceaux.travail!.avancer(1, 3, etape: 'photo');
    await tester.pump();
    expect(find.textContaining('Page 2 sur 3.'), findsOneWidget);
    banc.morceaux.travail!.finir();
    await banc.souffler();
  });

  testWidgets('PHO-04 une mauvaise photo est signalée avant la lecture', (tester) async {
    final banc = Banc(tester);
    await banc.monter();
    for (final (photo, defaut) in [
      ('/petite.jpg', 'trop petite'),
      ('/sombre.jpg', 'trop sombre'),
      ('/floue.jpg', 'floue'),
      ('/abimee.jpg', 'illisible'),
    ]) {
      await deposer(banc, [photo]);
      expect(find.text('Page 1, $defaut'), findsOneWidget);
      expect(find.textContaining('La 1 est à refaire'), findsOneWidget);
      await banc.bouton('Retirer');
    }
    expect(find.text('Montre-moi ta feuille.'), findsOneWidget);
  });

  testWidgets('PHO-07 après la lecture : les doutes d’abord, puis l’écoute avec la photo', (
    tester,
  ) async {
    final banc = Banc(tester)
      ..morceaux.relectureDesPhotos = Relecture(
        [
          Doute(
            genre: GenreDeDoute.rythme,
            mesure: 12,
            main: Main.droite,
            trouve: Beat(3.5),
            attendu: Beat(4),
          ),
        ],
        const [1, 9],
      );
    await banc.monter();
    await deposer(banc, ['/p1.jpg', '/p2.jpg']);
    await banc.etiquette('Lire les pages');
    await banc.souffler();
    banc.morceaux.travail!.finir();
    await banc.souffler();
    await banc.etiquette('Vérifier le doute');
    await banc.souffler();
    // La mesure 12 est sur la deuxième page.
    String photo() => tester.widget<ImageDeFichier>(find.byType(ImageDeFichier)).chemin;
    expect(photo(), '/p2.jpg');
    await banc.etiquette('C’est bon comme ça');
    await banc.souffler();
    banc.son.joues.clear();
    await banc.etiquette('Écouter en suivant la photo');
    expect(photo(), '/p1.jpg');
    expect(find.text('Page 1, mesure 1 sur 16'), findsOneWidget);
    // À 70 %, une mesure dure 3,43 secondes.
    await banc.attendre(const Duration(seconds: 30), image: 100);
    expect(find.text('Page 2, mesure 9 sur 16'), findsOneWidget);
    expect(photo(), '/p2.jpg');
    await banc.etiquette('Cette note est fausse');
    await banc.souffler();
    final v = banc.conteneur.read(controleProvider) as Verification;
    expect((v.doute.genre, v.doute.mesure), (GenreDeDoute.signale, 9));
    await banc.etiquette('C’est bon comme ça');
    await banc.souffler();
    banc.son.joues.clear();
    await banc.etiquette('Écouter en suivant la photo');
    await banc.attendre(const Duration(seconds: 57), image: 100);
    expect(banc.son.joues, hasLength(81));
    expect(find.text('Tout est vérifié.'), findsOneWidget);
  });

  testWidgets('PHO-08 une photo illisible explique quoi changer et n’ajoute rien', (tester) async {
    final banc = Banc(tester);
    await banc.monter();
    await deposer(banc, ['/p1.jpg']);
    await banc.etiquette('Lire la page');
    await banc.souffler();
    banc.morceaux.travail!.finir(RaisonEchec.photoIllisible);
    await banc.souffler();
    expect(find.text('Là, je ne vois rien.'), findsOneWidget);
    expect(find.textContaining('Pose la feuille à plat'), findsOneWidget);
    expect(banc.morceaux.fiches, hasLength(1));
    await banc.comparer('21-photo-illisible');
    // La page est toujours là, prête à être remplacée.
    await banc.etiquette('Reprendre la photo');
    await banc.souffler();
    expect(pages(tester), ['/p1.jpg']);
  });
}
