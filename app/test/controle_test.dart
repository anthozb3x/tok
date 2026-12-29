import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/fonctions/controle/controle_view_model.dart';
import 'package:tok_app/fonctions/morceau/morceau_etat.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Sillon;

import 'ecrans_test.dart' show disque;
import 'soutien/banc.dart';
import 'soutien/services_faux.dart';

final manque = Doute(
  genre: GenreDeDoute.rythme,
  mesure: 6,
  main: Main.droite,
  trouve: Beat(3.5),
  attendu: Beat(4),
  note: IdNote('n27'),
);

Banc bancAvec(WidgetTester tester, List<Doute> doutes) =>
    Banc(tester, morceaux: [lireOde().avecRelecture(Relecture(doutes))]);

void main() {
  Verification verification(Banc b) => b.conteneur.read(controleProvider) as Verification;

  testWidgets('CTL-05 un passage douteux se joue mais ne se grave pas, et l’app dit pourquoi', (
    tester,
  ) async {
    final banc = bancAvec(tester, [manque]);
    await banc.ouvrirOde(passage: 2);
    expect(find.text('Une mesure est à vérifier avant de graver ce passage.'), findsOneWidget);
    await banc.etiquette('Prise');
    await banc.jouerUnePrise();
    expect(find.textContaining('je ne la grave pas'), findsOneWidget);
    expect(banc.progression.disques, isEmpty);
    await banc.etiquette('Vérifier la mesure 6');
    await banc.souffler();
    expect(find.text('Il manque un demi-temps.'), findsOneWidget);
    // Un passage sans doute se grave, lui.
    await banc.ouvrirSansRemonter(passage: 1);
    await banc.etiquette('Prise');
    await banc.jouerUnePrise();
    expect(banc.progression.disques[idOde]!.graves, 1);
  });

  testWidgets('CTL-06 la vérification montre, fait écouter et laisse valider', (tester) async {
    final banc = bancAvec(tester, [
      manque,
      Doute(genre: GenreDeDoute.alteration, mesure: 9, main: Main.gauche, note: IdNote('n44')),
    ]);
    await banc.ouvrirOde(passage: 2);
    await banc.bouton('Vérifier la mesure 6');
    await banc.souffler();
    expect(find.text('Doute 1 sur 2, mesure 6, main droite'), findsOneWidget);
    expect(find.text('3,5 temps sur 4'), findsOneWidget);
    expect(find.text('Ta photo'), findsNothing);
    await banc.comparer('18-verifier-une-mesure');
    banc.son.joues.clear();
    await banc.etiquette('Écouter la mesure');
    await banc.attendre(const Duration(seconds: 5), image: 50);
    expect(banc.son.joues.map((j) => j.$1), [43, 67, 65, 64, 62]);
    await banc.etiquette('C’est bon comme ça');
    await banc.souffler();
    expect(find.text('Cette altération m’étonne.'), findsOneWidget);
    expect(banc.morceaux.ouverts[idOde]!.relecture.doutes.first.statut, StatutDeDoute.validee);
    await banc.etiquette('C’est bon comme ça');
    await banc.souffler();
    expect(find.text('Tout est vérifié.'), findsOneWidget);
    await banc.etiquette('Au livre');
    await banc.souffler();
    expect(banc.pose.doute, isNull);
  });

  testWidgets('CTL-06 la photo d’origine s’affiche si elle existe', (tester) async {
    final ode = lireOde();
    final banc = Banc(
      tester,
      morceaux: [
        MorceauOuvert(
          id: ode.id,
          morceau: ode.morceau,
          dessins: ode.dessins,
          relecture: Relecture([manque]),
          photos: const ['/photos/1.jpg'],
        ),
      ],
    );
    await banc.ouvrirOde(passage: 2);
    await banc.bouton('Vérifier la mesure 6');
    await banc.souffler();
    expect(find.text('Ta photo'), findsOneWidget);
    expect(tester.widget<ImageDeFichier>(find.byType(ImageDeFichier)).chemin, '/photos/1.jpg');
  });

  testWidgets('CTL-07 on choisit une note, on joue la bonne et on choisit sa durée', (
    tester,
  ) async {
    final banc = bancAvec(tester, [manque]);
    await banc.ouvrirOde(passage: 2);
    await banc.bouton('Vérifier la mesure 6');
    await banc.souffler();
    await banc.etiquette('Corriger');
    // La note en cause est déjà choisie.
    expect(verification(banc).brouillon!.note!.id.valeur, 'n27');
    await banc.comparer('19-corriger-une-mesure');
    // La touche de l'étiquette « Annuler » est une note comme les autres.
    await banc.jouer(47);
    expect(verification(banc).brouillon!.note!.hauteur!.midi, 47);
    await tester.tap(find.byType(BoutonDeFigure).last);
    await tester.pump();
    await banc.bouton('Ajouter une note');
    await banc.jouer(65);
    await banc.etiquette('Mettre un silence');
    await banc.bouton('Supprimer la note');
    await tester.tap(find.bySemanticsLabel('sol, noire'));
    await tester.pump();
    expect(verification(banc).brouillon!.choisie, 0);
    await banc.etiquette('Valider la mesure');
    await banc.souffler();
    final (mesure, gestes) = banc.morceaux.corrections.single;
    expect(mesure, 6);
    expect(gestes.map((g) => g.runtimeType), [
      ChangerNote,
      ChangerNote,
      AjouterNote,
      ChangerNote,
      MettreUnSilence,
      SupprimerNote,
    ]);
    expect(find.text('Tout est vérifié.'), findsOneWidget);
  });

  testWidgets('CTL-08 une correction efface la prise du passage et garde les autres', (
    tester,
  ) async {
    final banc = bancAvec(tester, [manque])
      ..progression.disques[idOde] = disque({1: 96, 2: 90, 4: 91});
    await banc.ouvrirOde(passage: 2);
    await banc.bouton('Vérifier la mesure 6');
    await banc.souffler();
    await banc.etiquette('Corriger');
    await banc.jouer(62);
    banc.morceaux.echecDeCorrection = const EchecImport(RaisonEchec.dessin);
    await banc.etiquette('Valider la mesure');
    await banc.souffler();
    // Un échec garde le brouillon et les prises.
    expect(find.textContaining('Je n’ai pas pu écrire'), findsOneWidget);
    expect(verification(banc).brouillon!.change, isTrue);
    expect(banc.progression.disques[idOde]!.graves, 3);
    banc.morceaux.echecDeCorrection = null;
    await banc.etiquette('Valider la mesure');
    await banc.souffler();
    expect(banc.progression.disques[idOde]!.sillons.keys, [1, 4]);
  });

  testWidgets('CTL-09 on annule un geste, ou une correction déjà écrite', (tester) async {
    final ode = lireOde();
    final banc = Banc(
      tester,
      morceaux: [
        MorceauOuvert(
          id: ode.id,
          morceau: ode.morceau,
          dessins: ode.dessins,
          relecture: Relecture([manque]),
          corrige: true,
        ),
      ],
    );
    await banc.ouvrirOde(passage: 2);
    await banc.bouton('Vérifier la mesure 6');
    await banc.souffler();
    await banc.etiquette('Corriger');
    await banc.jouer(62);
    await banc.jouer(60);
    await banc.etiquette('Annuler');
    expect(verification(banc).brouillon!.note!.hauteur!.midi, 62);
    await banc.etiquette('Annuler');
    expect(verification(banc).brouillon!.note!.hauteur!.midi, 64);
    await banc.etiquette('Retour');
    expect(verification(banc).brouillon, isNull);
    await banc.etiquette('Corriger');
    await banc.jouer(62);
    await banc.etiquette('Valider la mesure');
    await banc.souffler();
    expect(banc.morceaux.corrections, hasLength(1));
    await banc.etiquette('Annuler la dernière correction');
    await banc.souffler();
    expect(banc.morceaux.corrections, isEmpty);
  });

  testWidgets('CTL-10 « Cette note est fausse » crée un doute sur la mesure', (tester) async {
    final banc = Banc(tester);
    await banc.ouvrirOde(passage: 2);
    await banc.etiquette('Écouter');
    await banc.attendre(const Duration(seconds: 4), image: 100);
    await banc.bouton('Cette note est fausse');
    await banc.bouton('Cette note est fausse');
    final doute = banc.morceaux.ouverts[idOde]!.relecture.aVerifier.single;
    expect((doute.genre, doute.mesure), (GenreDeDoute.signale, 6));
    // L'écoute continue.
    expect(banc.pose.phase, isA<EnJeu>());
    await banc.etiquette('À toi de jouer');
    for (final midi in [64, 64, 65, 67, 67, 65, 64, 62]) {
      await banc.jouer(midi);
    }
    await banc.attendre(const Duration(seconds: 4), image: 100);
    await banc.bouton('Cette note est fausse');
    expect(find.textContaining('C’est noté, mesure 7.'), findsOneWidget);
    expect(banc.morceaux.ouverts[idOde]!.relecture.aVerifier, hasLength(2));
  });
}
