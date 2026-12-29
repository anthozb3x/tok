import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/bench.dart';

final root = Directory.current.parent;
final python = Platform.isWindows ? 'python' : 'python3';

String read(String path) => File('${root.path}/$path').readAsStringSync().replaceAll('\r\n', '\n');

/// A copy of what the verifier reads, to slip a mistake in.
Directory repositoryCopy() {
  final copy = Directory.systemTemp.createTempSync('tok');
  addTearDown(() => copy.deleteSync(recursive: true));
  for (final base in ['app/lib', 'app/test', 'packages', 'docs', 'tools', 'atelier']) {
    final source = Directory('${root.path}/$base');
    if (!source.existsSync()) continue;
    for (final f in source.listSync(recursive: true).whereType<File>()) {
      final path = f.path.substring(root.path.length).replaceAll(r'\', '/');
      if (!RegExp(r'\.(dart|py|md)$').hasMatch(path)) continue;
      File('${copy.path}$path')
        ..createSync(recursive: true)
        ..writeAsBytesSync(f.readAsBytesSync());
    }
  }
  return copy;
}

ProcessResult verify(Directory folder) =>
    Process.runSync(python, ['tools/verify.py', '--rapide'], workingDirectory: folder.path);

String verifyWith(String path, String content) {
  final copy = repositoryCopy();
  File('${copy.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(content);
  final result = verify(copy);
  expect(result.exitCode, 1);
  return '${result.stdout}';
}

void main() {
  test('SOC-01 the repository is a workspace with the app and the four packages', () {
    final pubspec = read('pubspec.yaml');
    for (final member in [
      'app',
      'packages/tok_domain',
      'packages/tok_application',
      'packages/tok_infra',
      'packages/tok_design',
    ]) {
      expect(pubspec, contains('  - $member\n'));
      expect(read('$member/pubspec.yaml'), contains('resolution: workspace'));
    }
  });

  testWidgets('SOC-02 the app starts and is called Tok', (tester) async {
    await Bench(tester).mount();
    expect(tester.widget<WidgetsApp>(find.byType(WidgetsApp)).title, 'Tok');
    final main = read('app/windows/runner/main.cpp');
    expect(main, contains('size(1440, 900)'));
    expect(main, contains('L"Tok"'));
    final window = read('app/windows/runner/win32_window.cpp');
    expect(window, contains('kLargeurMin = 1180'));
    expect(window, contains('kHauteurMin = 720'));
    expect(window, contains('case WM_GETMINMAXINFO'));
  });

  test('SOC-03 the verifier succeeds on the repository', () {
    final result = verify(repositoryCopy());
    expect(result.stdout, contains('Tout est bon.'));
    expect(result.exitCode, 0);
  });

  test('SOC-04 a forbidden import in the domain fails the verification', () {
    final output = verifyWith(
      'packages/tok_domain/lib/faute.dart',
      "import 'package:flutter/widgets.dart';\n",
    );
    expect(output, contains('le domaine est en Dart pur'));
    expect(
      verifyWith('app/lib/features/x/x_view.dart', "import '../services.dart';\n"),
      contains('une Vue passe par son ViewModel'),
    );
  });

  test('SOC-05 the CI verifies on Linux and builds on Windows', () {
    final ci = read('.github/workflows/ci.yml');
    expect(ci, contains('branches: [construction, main'));
    expect(ci, contains('python tools/verify.py'));
    expect(ci, contains('runs-on: windows-latest'));
    expect(ci, contains('flutter build windows'));
    expect(ci, contains('versions.env'));
  });

  test('SOC-06 the CI publishes the Windows app as an artifact', () {
    expect(read('.github/workflows/ci.yml'), contains('actions/upload-artifact'));
  });

  testWidgets('SOC-07 the fonts and their license are in the assets', (tester) async {
    for (final (font, license) in [
      ('BricolageGrotesque', 'OFL-BricolageGrotesque'),
      ('Onest', 'OFL-Onest'),
    ]) {
      final octets = await rootBundle.load('packages/tok_design/fonts/$font.ttf');
      expect(octets.lengthInBytes, greaterThan(50000));
      final text = await rootBundle.loadString('packages/tok_design/fonts/licences/$license.txt');
      expect(text, contains('SIL OPEN FONT LICENSE'));
    }
  });

  test('SOC-08 a copied block, a file too long and a handwritten style are refused', () {
    final block = [for (var i = 0; i < 12; i++) 'final v$i = calcul$i(1);'].join('\n');
    final copy = repositoryCopy();
    File('${copy.path}/packages/tok_domain/lib/un.dart').writeAsStringSync(block);
    File('${copy.path}/packages/tok_domain/lib/deux.dart')
        .writeAsStringSync(block.replaceAll('(1)', '(2)'));
    expect(verify(copy).stdout, contains('à mettre en commun'));

    final long = [for (var i = 0; i < 301; i++) 'final w$i = $i;'].join('\n');
    expect(verifyWith('packages/tok_domain/lib/long.dart', long), contains('à découper'));
    expect(
      verifyWith('app/lib/features/x/x_view.dart', 'final s = TextStyle();\n'),
      contains('un écran assemble les widgets de tok_design'),
    );
  });
}
