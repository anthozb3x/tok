import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/app_tok.dart';

final racine = Directory.current.parent;
final python = Platform.isWindows ? 'python' : 'python3';

String lire(String chemin) =>
    File('${racine.path}/$chemin').readAsStringSync().replaceAll('\r\n', '\n');

/// Une copie de ce que le vérificateur lit, pour y glisser une faute.
Directory copieDuDepot() {
  final copie = Directory.systemTemp.createTempSync('tok');
  addTearDown(() => copie.deleteSync(recursive: true));
  for (final base in ['app/lib', 'app/test', 'packages', 'docs', 'outils', 'atelier']) {
    final source = Directory('${racine.path}/$base');
    if (!source.existsSync()) continue;
    for (final f in source.listSync(recursive: true).whereType<File>()) {
      final chemin = f.path.substring(racine.path.length).replaceAll(r'\', '/');
      if (!RegExp(r'\.(dart|py|md)$').hasMatch(chemin)) continue;
      File('${copie.path}$chemin')
        ..createSync(recursive: true)
        ..writeAsBytesSync(f.readAsBytesSync());
    }
  }
  return copie;
}

ProcessResult verifier(Directory ou) =>
    Process.runSync(python, ['outils/verifier.py', '--rapide'], workingDirectory: ou.path);

String verifierAvec(String chemin, String contenu) {
  final copie = copieDuDepot();
  File('${copie.path}/$chemin')
    ..createSync(recursive: true)
    ..writeAsStringSync(contenu);
  final resultat = verifier(copie);
  expect(resultat.exitCode, 1);
  return '${resultat.stdout}';
}

void main() {
  test('SOC-01 le dépôt est un espace de travail avec app et les quatre paquets', () {
    final pubspec = lire('pubspec.yaml');
    for (final membre in [
      'app',
      'packages/tok_domaine',
      'packages/tok_application',
      'packages/tok_infra',
      'packages/tok_design',
    ]) {
      expect(pubspec, contains('  - $membre\n'));
      expect(lire('$membre/pubspec.yaml'), contains('resolution: workspace'));
    }
  });

  testWidgets("SOC-02 l'app démarre et s'appelle Tok", (tester) async {
    await tester.pumpWidget(const AppTok());
    expect(tester.widget<WidgetsApp>(find.byType(WidgetsApp)).title, 'Tok');
    final principal = lire('app/windows/runner/main.cpp');
    expect(principal, contains('size(1440, 900)'));
    expect(principal, contains('L"Tok"'));
    final fenetre = lire('app/windows/runner/win32_window.cpp');
    expect(fenetre, contains('kLargeurMin = 1180'));
    expect(fenetre, contains('kHauteurMin = 720'));
    expect(fenetre, contains('case WM_GETMINMAXINFO'));
  });

  test('SOC-03 le vérificateur réussit sur le dépôt', () {
    final resultat = verifier(copieDuDepot());
    expect(resultat.stdout, contains('Tout est bon.'));
    expect(resultat.exitCode, 0);
  });

  test('SOC-04 un import interdit dans le domaine fait échouer la vérification', () {
    final sortie = verifierAvec(
      'packages/tok_domaine/lib/faute.dart',
      "import 'package:flutter/widgets.dart';\n",
    );
    expect(sortie, contains('le domaine est en Dart pur'));
  });

  test('SOC-05 la CI vérifie sur Linux et construit sur Windows', () {
    final ci = lire('.github/workflows/ci.yml');
    expect(ci, contains('branches: [construction, main'));
    expect(ci, contains('python outils/verifier.py'));
    expect(ci, contains('runs-on: windows-latest'));
    expect(ci, contains('flutter build windows'));
    expect(ci, contains('versions.env'));
  });

  test("SOC-06 la CI publie l'app Windows en artefact", () {
    expect(lire('.github/workflows/ci.yml'), contains('actions/upload-artifact'));
  });

  testWidgets('SOC-07 les polices et leur licence sont dans les assets', (tester) async {
    for (final (police, licence) in [
      ('BricolageGrotesque', 'OFL-BricolageGrotesque'),
      ('Onest', 'OFL-Onest'),
    ]) {
      final octets = await rootBundle.load('packages/tok_design/fonts/$police.ttf');
      expect(octets.lengthInBytes, greaterThan(50000));
      final texte = await rootBundle.loadString('packages/tok_design/fonts/licences/$licence.txt');
      expect(texte, contains('SIL OPEN FONT LICENSE'));
    }
  });

  test('SOC-08 un bloc copié, un fichier trop long et un style écrit à la main sont refusés', () {
    final bloc = [for (var i = 0; i < 12; i++) 'final v$i = calcul$i(1);'].join('\n');
    final copie = copieDuDepot();
    File('${copie.path}/packages/tok_domaine/lib/un.dart').writeAsStringSync(bloc);
    File('${copie.path}/packages/tok_domaine/lib/deux.dart')
        .writeAsStringSync(bloc.replaceAll('(1)', '(2)'));
    expect(verifier(copie).stdout, contains('à mettre en commun'));

    final long = [for (var i = 0; i < 301; i++) 'final w$i = $i;'].join('\n');
    expect(verifierAvec('packages/tok_domaine/lib/long.dart', long), contains('à découper'));
    expect(
      verifierAvec('app/lib/fonctions/x/x_vue.dart', 'final s = TextStyle();\n'),
      contains('un écran assemble les widgets de tok_design'),
    );
  });
}
