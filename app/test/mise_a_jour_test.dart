import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/fonctions/navigation/navigation_view_model.dart';
import 'package:tok_domaine/tok_domaine.dart';

import 'soutien/banc.dart';
import 'soutien/tous_les_ecrans.dart' show nouvelleVersion;

const _avis = 'Une nouvelle version est là';

Future<Banc> _repertoire(WidgetTester tester, {bool chercher = true, bool publiee = true}) async {
  final banc = Banc(tester, reglages: Reglages(accueilVu: true, chercherMisesAJour: chercher));
  if (publiee) banc.miseAJour.publiee = nouvelleVersion;
  await banc.monter();
  await banc.aller(const LieuRepertoire());
  await banc.souffler();
  return banc;
}

void main() {
  testWidgets('MAJ-02 l’avis est au répertoire et mène au bouton', (tester) async {
    final banc = await _repertoire(tester);
    expect(banc.miseAJour.demandes, 0);
    await banc.bouton(_avis);
    expect(find.text('Version 9.0.0'), findsOneWidget);
    expect(banc.miseAJour.demandes, 0);
  });

  testWidgets('MAJ-02 sans rien de neuf, aucun avis', (tester) async {
    final banc = await _repertoire(tester, publiee: false);
    expect(banc.miseAJour.recherches, 1);
    expect(find.text(_avis), findsNothing);
  });

  testWidgets('MAJ-03 télécharger, annuler, rater, puis installer', (tester) async {
    final banc = await _repertoire(tester);
    await banc.bouton(_avis);
    await banc.bouton('Mettre à jour');
    banc.miseAJour.avancer(0.42);
    await tester.pump();
    expect(find.textContaining('42 %'), findsOneWidget);

    await banc.bouton('Annuler');
    await banc.souffler();
    expect(banc.miseAJour.installees, isEmpty);

    await banc.bouton('Mettre à jour');
    banc.miseAJour.finir(EchecTelechargement.reseau);
    await banc.souffler();
    expect(find.text(EchecTelechargement.reseau.message), findsOneWidget);
    expect(banc.miseAJour.installees, isEmpty);

    await banc.bouton('Mettre à jour');
    banc.miseAJour.finir();
    await banc.souffler();
    expect(banc.miseAJour.installees, [const Version(9, 0, 0)]);
  });

  testWidgets('MAJ-05 si Windows bloque l’installeur, Tok le dit et reste ouvert', (tester) async {
    final banc = await _repertoire(tester);
    banc.miseAJour.ouvreLInstalleur = false;
    await banc.bouton(_avis);
    await banc.bouton('Mettre à jour');
    banc.miseAJour.finir();
    await banc.souffler();
    expect(find.textContaining('Windows a bloqué'), findsOneWidget);
    expect(find.text('Mettre à jour'), findsOneWidget);
  });

  testWidgets('MAJ-06 réglage éteint, Tok ne demande rien ; rallumé, il cherche', (tester) async {
    final banc = await _repertoire(tester, chercher: false);
    expect(banc.miseAJour.recherches, 0);
    await banc.aller(const LieuReglages(PageDeReglages.aPropos));
    await tester.tap(interrupteur('Mises à jour'));
    await banc.souffler();
    expect(banc.miseAJour.recherches, 1);
    expect(find.text('Version 9.0.0'), findsOneWidget);
  });

  testWidgets('MAJ-06 couper le réglage arrête aussi un téléchargement', (tester) async {
    final banc = await _repertoire(tester);
    await banc.bouton(_avis);
    await banc.bouton('Mettre à jour');
    await tester.tap(interrupteur('Mises à jour'));
    await banc.souffler();
    expect(find.text('Version 9.0.0'), findsNothing);
    expect(banc.miseAJour.installees, isEmpty);
  });

  test('MAJ-07 publier demande un humain, main et des tests réussis', () {
    final ci = File('../.github/workflows/ci.yml').readAsStringSync();
    final job = ci.split('\n  publier:').last;
    expect(job, contains('needs: [verifier, windows]'));
    expect(job, contains("github.event_name == 'workflow_dispatch'"));
    expect(job, contains("github.ref == 'refs/heads/main'"));
  });
}
