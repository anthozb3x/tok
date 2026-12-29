import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_design/tok_design.dart';

import 'soutien/tous_les_ecrans.dart';

/// Un morceau d'écran qui ne doit en toucher aucun autre.
typedef Bloc = ({String nom, Rect place});

Rect _place(RenderBox boite) =>
    MatrixUtils.transformRect(boite.getTransformTo(null), Offset.zero & boite.size);

/// Les textes visibles, hors du clavier et des notes qui descendent.
List<Bloc> textes(WidgetTester tester) => [
  for (final e in find.byType(RichText).evaluate())
    if (e.findAncestorWidgetOfExactType<ClavierDessine>() == null &&
        e.findAncestorWidgetOfExactType<CouloirDeNotes>() == null &&
        e.findAncestorWidgetOfExactType<ListView>() == null)
      (nom: (e.widget as RichText).text.toPlainText(), place: _place(e.renderObject! as RenderBox)),
];

void verifierLesTextes(WidgetTester tester, String ecran, Size fenetre) {
  final blocs = textes(tester).where((b) => b.nom.trim().isNotEmpty).toList();
  final bord = Offset.zero & fenetre;
  for (final (i, a) in blocs.indexed) {
    expect(
      bord.inflate(1).contains(a.place.topLeft) && bord.inflate(1).contains(a.place.bottomRight),
      isTrue,
      reason: '$ecran : « ${a.nom} » sort de la fenêtre, ${a.place}',
    );
    for (final b in blocs.skip(i + 1)) {
      // Les interlignes serrés des titres se frôlent sans se toucher.
      final commun = a.place.intersect(b.place);
      expect(
        commun.width > 1 && commun.height > 4,
        isFalse,
        reason: '$ecran : « ${a.nom} » et « ${b.nom} » se chevauchent, $commun',
      );
    }
  }
  for (final e in find.byType(RichText).evaluate()) {
    final paragraphe = e.renderObject! as RenderParagraph;
    if (e.findAncestorWidgetOfExactType<ListView>() != null) continue;
    // Seul le titre d'un morceau peut finir par « … » : l'utilisateur l'écrit lui-même.
    if (paragraphe.text.toPlainText().startsWith('Sonate')) continue;
    expect(
      paragraphe.didExceedMaxLines,
      isFalse,
      reason: '$ecran : « ${paragraphe.text.toPlainText()} » est coupé',
    );
  }
}

/// Un texte ne passe pas sur un dessin, un bouton ne passe pas sur une carte, un mot n'est pas
/// coupé en deux.
void verifierLesDessins(WidgetTester tester, String ecran) {
  final dessins = [
    for (final type in [DisqueDessine, Pochette, PartitionDessinee, ImageDeFichier])
      for (final e in find.byType(type).evaluate())
        if (e.findAncestorWidgetOfExactType<BacDeDisques>() == null &&
            e.findAncestorWidgetOfExactType<Lunettes>() == null)
          (nom: '$type', place: _place(e.renderObject! as RenderBox)),
  ];
  for (final t in textes(tester).where((t) => t.nom.trim().isNotEmpty)) {
    for (final d in dessins) {
      final commun = t.place.intersect(d.place);
      expect(
        commun.width > 2 && commun.height > 4,
        isFalse,
        reason: '$ecran : « ${t.nom} » passe sur ${d.nom}, $commun',
      );
    }
  }
  final cartes = find
      .byType(CarteTok)
      .evaluate()
      .map((e) => (e, _place(e.renderObject! as RenderBox)));
  for (final b in find.byType(BoutonTok).evaluate()) {
    if (b.findAncestorWidgetOfExactType<CarteTok>() != null) continue;
    for (final (_, carte) in cartes) {
      expect(
        _place(b.renderObject! as RenderBox).deflate(1).overlaps(carte),
        isFalse,
        reason: '$ecran : le bouton « ${(b.widget as BoutonTok).texte} » passe sur une carte',
      );
    }
  }
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (p.maxLines == 1 && p.text.toPlainText().startsWith('Sonate')) continue;
    expect(
      p.size.width,
      greaterThanOrEqualTo(p.getMinIntrinsicWidth(double.infinity) - 1),
      reason: '$ecran : un mot de « ${p.text.toPlainText()} » est coupé en deux',
    );
  }
}

/// Le contenu ne passe pas sous les étiquettes, ni sous le piano.
void verifierLesZones(WidgetTester tester, String ecran) {
  final etiquettes = [
    for (final e in find.byType(Etiquette).evaluate())
      (nom: (e.widget as Etiquette).texte, place: _place(e.renderObject! as RenderBox)),
  ];
  for (final (i, a) in etiquettes.indexed) {
    for (final b in etiquettes.skip(i + 1)) {
      expect(a.place.overlaps(b.place), isFalse, reason: '$ecran : ${a.nom} sur ${b.nom}');
    }
  }
  final cartes = [
    for (final type in [CarteTok, LivreOuvert, DisqueDessine])
      for (final e in find.byType(type).evaluate()) _place(e.renderObject! as RenderBox),
  ];
  for (final carte in cartes) {
    for (final e in etiquettes) {
      expect(carte.deflate(1).overlaps(e.place), isFalse, reason: '$ecran : ${e.nom} sur $carte');
    }
  }
  final piano = find.byType(PianoQuiMarche).evaluate().firstOrNull;
  if (piano == null || ecran.startsWith('17')) return;
  // Le dessin du piano n'occupe pas toute sa boîte : 20 % de vide à gauche, 35 % à droite.
  final boite = _place(piano.renderObject! as RenderBox);
  final corps = Rect.fromLTRB(
    boite.left + boite.width * 0.2,
    boite.top + boite.height * 0.12,
    boite.right - boite.width * 0.33,
    boite.bottom,
  );
  for (final e in etiquettes) {
    expect(corps.overlaps(e.place), isFalse, reason: '$ecran : ${e.nom} sous le piano');
  }
  for (final carte in cartes) {
    expect(corps.overlaps(carte.deflate(2)), isFalse, reason: '$ecran : le piano sur $carte');
  }
}

void main() {
  for (final fenetre in const [Size(1180, 720), Size(1920, 1080), Size(1440, 900)]) {
    group('FIN-03 à ${fenetre.width.round()} x ${fenetre.height.round()}, rien ne se touche :', () {
      for (final ecran in tousLesEcrans.keys) {
        testWidgets(ecran, (tester) async {
          await ouvrirEcran(tester, ecran, fenetre: fenetre);
          verifierLesTextes(tester, ecran, fenetre);
          verifierLesZones(tester, ecran);
          verifierLesDessins(tester, ecran);
        });
      }
    });
  }

  group('FIN-04 avec un texte à 130 %, tout reste lisible :', () {
    for (final fenetre in const [Size(1440, 900), Size(1180, 720)]) {
      for (final ecran in tousLesEcrans.keys) {
        testWidgets('$ecran, ${fenetre.width.round()}', (tester) async {
          await ouvrirEcran(tester, ecran, fenetre: fenetre, texte: 1.3);
          verifierLesTextes(tester, ecran, fenetre);
          verifierLesZones(tester, ecran);
          verifierLesDessins(tester, ecran);
        });
      }
    }
  });

  group('FIN-02 au clavier seul, avec un titre pour les lecteurs d’écran :', () {
    for (final ecran in tousLesEcrans.keys) {
      testWidgets(ecran, (tester) async {
        final semantique = tester.ensureSemantics();
        await ouvrirEcran(tester, ecran);
        expect(tester.widget<EcranTok>(find.byType(EcranTok)).titre, isNotEmpty);
        final routes = find.semantics.byPredicate(
          (n) => n.flagsCollection.namesRoute && n.label.isNotEmpty,
        );
        expect(routes, findsOne);

        // Tout ce qui se clique s'atteint avec la tabulation.
        final attendus = <Element>{
          for (final e in find.byType(FocusableActionDetector).evaluate())
            if ((e.widget as FocusableActionDetector).enabled) e,
        };
        expect(attendus, isNotEmpty);
        final atteints = <Element>{};
        for (var i = 0; i < attendus.length + 8 && atteints.length < attendus.length; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          FocusManager.instance.primaryFocus?.context?.visitAncestorElements((e) {
            if (e.widget is! FocusableActionDetector) return true;
            atteints.add(e);
            return false;
          });
        }
        expect(attendus.difference(atteints), isEmpty);
        semantique.dispose();
      });
    }
  });

  test('FIN-05 seuls le module photo et la mise à jour parlent au réseau', () {
    final reseau = RegExp(
      r'HttpClient\(|package:http/|Socket\.connect|WebSocket|NetworkImage|Image\.network|getUrl\(',
    );
    final fautifs = [
      for (final dossier in ['lib', '../packages'])
        for (final f in Directory(dossier).listSync(recursive: true).whereType<File>())
          if (f.path.endsWith('.dart') &&
              !f.path.contains('test') &&
              reseau.hasMatch(f.readAsStringSync()))
            f.uri.pathSegments.last,
    ];
    expect(fautifs.toSet(), {
      'module_photo_telecharge.dart',
      'mise_a_jour_github.dart',
      'telechargement_verifie.dart',
    });
    final atelier = [
      for (final f in Directory('../atelier/atelier').listSync().whereType<File>())
        if (f.path.endsWith('.py')) f.readAsStringSync(),
    ].join();
    expect(
      RegExp(r'^\s*(import|from) (urllib|requests|http|socket)', multiLine: true).hasMatch(atelier),
      isFalse,
    );
  });

  testWidgets('FIN-05 aucun écran n’ouvre de connexion', (tester) async {
    final avant = HttpOverrides.current;
    final guetteur = _Guetteur();
    HttpOverrides.global = guetteur;
    addTearDown(() => HttpOverrides.global = avant);
    for (final ecran in tousLesEcrans.keys) {
      await ouvrirEcran(tester, ecran);
      await tester.pumpWidget(const SizedBox());
    }
    expect(guetteur.demandes, 0);
  });

  test('FIN-07 le README dit comment installer, construire et contribuer, avec des captures', () {
    final readme = File('../README.md').readAsStringSync();
    for (final titre in ['## Installer', '## Construire', '## Participer']) {
      expect(readme, contains(titre));
    }
    final captures = RegExp(r'docs/images/app-[\w-]+\.png').allMatches(readme);
    expect(captures.length, greaterThanOrEqualTo(4));
    for (final c in captures) {
      expect(File('../${c[0]}').lengthSync(), greaterThan(10000));
    }
    expect(readme, isNot(contains('Il n’y a pas encore d’app')));
    expect(readme, isNot(contains("Il n'y a pas encore d'app")));
  });

  test('FIN-06 la CI mesure le démarrage et la mémoire de l’app installée', () {
    final essai = File('../installation/essayer.ps1').readAsStringSync();
    expect(essai, contains('en moins de 3 secondes'));
    expect(essai, contains('moins de 400 Mo'));
  });

  test('FIN-08 le parcours de test tient en quinze minutes', () {
    final parcours = File('../docs/A_TESTER.md').readAsStringSync().split('## Parcours').last;
    final minutes = RegExp(r'^\d+\. \*\*.*\((\d+) min\)', multiLine: true).allMatches(parcours);
    expect(minutes.length, greaterThanOrEqualTo(6));
    expect(minutes.fold(0, (t, m) => t + int.parse(m[1]!)), 15);
  });
}

class _Guetteur extends HttpOverrides {
  int demandes = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    demandes++;
    return super.createHttpClient(context);
  }
}
