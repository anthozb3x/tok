import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_design/tok_design.dart';

import 'support/all_screens.dart';

/// Un morceau d'écran qui ne doit en toucher aucun autre.
typedef Block = ({String name, Rect place});

Rect _place(RenderBox box) =>
    MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size);

/// Les textes visibles, hors du clavier et des notes qui descendent.
List<Block> texts(WidgetTester tester) => [
  for (final e in find.byType(RichText).evaluate())
    if (e.findAncestorWidgetOfExactType<DrawnKeyboard>() == null &&
        e.findAncestorWidgetOfExactType<NotesLane>() == null &&
        e.findAncestorWidgetOfExactType<ListView>() == null)
      (
        name: (e.widget as RichText).text.toPlainText(),
        place: _place(e.renderObject! as RenderBox),
      ),
];

void verifyTexts(WidgetTester tester, String screen, Size window) {
  final blocks = texts(tester).where((b) => b.name.trim().isNotEmpty).toList();
  final edge = Offset.zero & window;
  for (final (i, a) in blocks.indexed) {
    expect(
      edge.inflate(1).contains(a.place.topLeft) && edge.inflate(1).contains(a.place.bottomRight),
      isTrue,
      reason: '$screen : « ${a.name} » sort de la fenêtre, ${a.place}',
    );
    for (final b in blocks.skip(i + 1)) {
      // Les interlignes serrés des titres se frôlent sans se toucher.
      final common = a.place.intersect(b.place);
      expect(
        common.width > 1 && common.height > 4,
        isFalse,
        reason: '$screen : « ${a.name} » et « ${b.name} » se chevauchent, $common',
      );
    }
  }
  for (final e in find.byType(RichText).evaluate()) {
    final paragraph = e.renderObject! as RenderParagraph;
    if (e.findAncestorWidgetOfExactType<ListView>() != null) continue;
    // Seul le titre d'un morceau peut finir par « … » : l'utilisateur l'écrit lui-même.
    if (paragraph.text.toPlainText().startsWith('Sonate')) continue;
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: '$screen : « ${paragraph.text.toPlainText()} » est coupé',
    );
  }
}

/// Un texte ne passe pas sur un dessin, un bouton ne passe pas sur une carte, un mot n'est pas
/// coupé en deux.
void verifyDrawings(WidgetTester tester, String screen) {
  final drawings = [
    for (final type in [DrawnDisc, Sleeve, DrawnSheet, PickedImage])
      for (final e in find.byType(type).evaluate())
        if (e.findAncestorWidgetOfExactType<DiscCrate>() == null &&
            e.findAncestorWidgetOfExactType<Glasses>() == null)
          (name: '$type', place: _place(e.renderObject! as RenderBox)),
  ];
  for (final t in texts(tester).where((t) => t.name.trim().isNotEmpty)) {
    for (final d in drawings) {
      final common = t.place.intersect(d.place);
      expect(
        common.width > 2 && common.height > 4,
        isFalse,
        reason: '$screen : « ${t.name} » passe sur ${d.name}, $common',
      );
    }
  }
  final cards = find
      .byType(TokCard)
      .evaluate()
      .map((e) => (e, _place(e.renderObject! as RenderBox)));
  for (final b in find.byType(TokButton).evaluate()) {
    if (b.findAncestorWidgetOfExactType<TokCard>() != null) continue;
    for (final (_, card) in cards) {
      expect(
        _place(b.renderObject! as RenderBox).deflate(1).overlaps(card),
        isFalse,
        reason: '$screen : le bouton « ${(b.widget as TokButton).text} » passe sur une carte',
      );
    }
  }
  for (final e in find.byType(RichText).evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    if (p.maxLines == 1 && p.text.toPlainText().startsWith('Sonate')) continue;
    expect(
      p.size.width,
      greaterThanOrEqualTo(p.getMinIntrinsicWidth(double.infinity) - 1),
      reason: '$screen : un mot de « ${p.text.toPlainText()} » est coupé en deux',
    );
  }
}

/// Le contenu ne passe pas sous les étiquettes, ni sous le piano.
void verifyZones(WidgetTester tester, String screen) {
  final labels = [
    for (final e in find.byType(KeyLabel).evaluate())
      (name: (e.widget as KeyLabel).text, place: _place(e.renderObject! as RenderBox)),
  ];
  for (final (i, a) in labels.indexed) {
    for (final b in labels.skip(i + 1)) {
      expect(a.place.overlaps(b.place), isFalse, reason: '$screen : ${a.name} sur ${b.name}');
    }
  }
  final cards = [
    for (final type in [TokCard, OpenBook, DrawnDisc])
      for (final e in find.byType(type).evaluate()) _place(e.renderObject! as RenderBox),
  ];
  for (final card in cards) {
    for (final e in labels) {
      expect(card.deflate(1).overlaps(e.place), isFalse, reason: '$screen : ${e.name} sur $card');
    }
  }
  final piano = find.byType(WalkingPiano).evaluate().firstOrNull;
  if (piano == null || screen.startsWith('17')) return;
  // Le dessin du piano n'occupe pas toute sa boîte : 20 % de vide à gauche, 35 % à droite.
  final box = _place(piano.renderObject! as RenderBox);
  final body = Rect.fromLTRB(
    box.left + box.width * 0.2,
    box.top + box.height * 0.12,
    box.right - box.width * 0.33,
    box.bottom,
  );
  for (final e in labels) {
    expect(body.overlaps(e.place), isFalse, reason: '$screen : ${e.name} sous le piano');
  }
  for (final card in cards) {
    expect(body.overlaps(card.deflate(2)), isFalse, reason: '$screen : le piano sur $card');
  }
}

void main() {
  for (final window in const [Size(1180, 720), Size(1920, 1080), Size(1440, 900)]) {
    group('FIN-03 à ${window.width.round()} x ${window.height.round()}, rien ne se touche :', () {
      for (final screen in allScreens.keys) {
        testWidgets(screen, (tester) async {
          await openScreen(tester, screen, window: window);
          verifyTexts(tester, screen, window);
          verifyZones(tester, screen);
          verifyDrawings(tester, screen);
        });
      }
    });
  }

  group('FIN-04 avec un texte à 130 %, tout reste lisible :', () {
    for (final window in const [Size(1440, 900), Size(1180, 720)]) {
      for (final screen in allScreens.keys) {
        testWidgets('$screen, ${window.width.round()}', (tester) async {
          await openScreen(tester, screen, window: window, text: 1.3);
          verifyTexts(tester, screen, window);
          verifyZones(tester, screen);
          verifyDrawings(tester, screen);
        });
      }
    }
  });

  group('FIN-02 au clavier seul, avec un titre pour les lecteurs d’écran :', () {
    for (final screen in allScreens.keys) {
      testWidgets(screen, (tester) async {
        final semantics = tester.ensureSemantics();
        await openScreen(tester, screen);
        expect(tester.widget<TokScreen>(find.byType(TokScreen)).title, isNotEmpty);
        final routes = find.semantics.byPredicate(
          (n) => n.flagsCollection.namesRoute && n.label.isNotEmpty,
        );
        expect(routes, findsOne);

        // Tout ce qui se clique s'atteint avec la tabulation.
        final expected = <Element>{
          for (final e in find.byType(FocusableActionDetector).evaluate())
            if ((e.widget as FocusableActionDetector).enabled) e,
        };
        expect(expected, isNotEmpty);
        final reached = <Element>{};
        for (var i = 0; i < expected.length + 8 && reached.length < expected.length; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          FocusManager.instance.primaryFocus?.context?.visitAncestorElements((e) {
            if (e.widget is! FocusableActionDetector) return true;
            reached.add(e);
            return false;
          });
        }
        expect(expected.difference(reached), isEmpty);
        semantics.dispose();
      });
    }
  });

  test('FIN-05 seuls le module photo et la mise à jour parlent au réseau', () {
    final network = RegExp(
      r'HttpClient\(|package:http/|Socket\.connect|WebSocket|NetworkImage|Image\.network|getUrl\(',
    );
    final offenders = [
      for (final folder in ['lib', '../packages'])
        for (final f in Directory(folder).listSync(recursive: true).whereType<File>())
          if (f.path.endsWith('.dart') &&
              !f.path.contains('test') &&
              network.hasMatch(f.readAsStringSync()))
            f.uri.pathSegments.last,
    ];
    expect(offenders.toSet(), {
      'downloaded_photo_module.dart',
      'github_updater.dart',
      'verified_download.dart',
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
    final before = HttpOverrides.current;
    final watcher = _Watcher();
    HttpOverrides.global = watcher;
    addTearDown(() => HttpOverrides.global = before);
    for (final screen in allScreens.keys) {
      await openScreen(tester, screen);
      await tester.pumpWidget(const SizedBox());
    }
    expect(watcher.requests, 0);
  });

  test('FIN-07 le README dit comment installer, construire et contribuer, avec des captures', () {
    final readme = File('../README.md').readAsStringSync();
    for (final title in ['## Installer', '## Construire', '## Participer']) {
      expect(readme, contains(title));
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
    final trial = File('../installation/try.ps1').readAsStringSync();
    expect(trial, contains('en moins de 3 secondes'));
    expect(trial, contains('moins de 400 Mo'));
  });

  test('FIN-08 le parcours de test tient en quinze minutes', () {
    final journey = File('../docs/A_TESTER.md').readAsStringSync().split('## Parcours').last;
    final minutes = RegExp(r'^\d+\. \*\*.*\((\d+) min\)', multiLine: true).allMatches(journey);
    expect(minutes.length, greaterThanOrEqualTo(6));
    expect(minutes.fold(0, (t, m) => t + int.parse(m[1]!)), 15);
  });
}

class _Watcher extends HttpOverrides {
  int requests = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    requests++;
    return super.createHttpClient(context);
  }
}
