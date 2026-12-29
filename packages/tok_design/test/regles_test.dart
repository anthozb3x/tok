import 'dart:io';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_design/tok_design.dart';

import 'gallery/gallery.dart';

Iterable<File> sources(String folder) =>
    Directory(folder)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

double contrast(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  final readme = File('../../docs/design/README.md').readAsStringSync();

  test('DES-01 les tons du design sont là, et aucune autre couleur', () {
    final expected = {
      ...RegExp(r'\| `#([0-9A-F]{6})` \|').allMatches(readme).map((m) => m[1]!),
      ...RegExp(r'sillons `#([0-9A-F]{6})`').allMatches(readme).map((m) => m[1]!),
    };
    final tones = File('lib/src/base/tones.dart').readAsStringSync();
    final written = RegExp(r'Color\(0xFF([0-9A-F]{6})\)')
        .allMatches(tones)
        .map((m) => m[1]!)
        .toSet();
    expect(written, expected);
    expect(written, hasLength(10));

    final color = RegExp(r'\bColor\(|Color\.from|Colors\.|\.withValues|\.withOpacity');
    for (final f in [...sources('lib'), ...sources('../../app/lib')]) {
      if (f.path.endsWith('tones.dart')) continue;
      expect(color.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  test('DES-02 les styles de texte prennent les deux polices de la marque', () {
    for (final style in [Typo.title(Typo.screenTitleSize), Typo.title()]) {
      expect(style.fontFamily, contains('Bricolage Grotesque'));
      expect(style.fontWeight, FontWeight.w800);
    }
    expect(Typo.title(100).letterSpacing, closeTo(-3.5, 0.001));
    for (final style in [Typo.body(), Typo.note(), Typo.action()]) {
      expect(style.fontFamily, contains('Onest'));
      expect(style.fontSize, inInclusiveRange(15, 20));
    }
  });

  test('DES-11 chaque couple texte et fond a un contraste d’au moins 4,5', () {
    for (final (text, background) in [
      (Tones.ink, Tones.paper),
      (Tones.ink, Tones.lightPaper),
      (Tones.ink, Tones.darkPaper),
      (Tones.ink, Tones.offKey),
      (Tones.softText, Tones.paper),
      (Tones.softText, Tones.lightPaper),
      (Tones.paper, Tones.ink),
      (Tones.paper, Tones.groove),
    ]) {
      expect(
        contrast(text, background),
        greaterThanOrEqualTo(4.5),
        reason: '$text sur $background',
      );
    }
    // Les tons trop pâles ne servent jamais à écrire.
    for (final f in sources('lib').where((f) => !f.path.endsWith('tones.dart'))) {
      expect(
        RegExp(r'Typo\.\w+\([^)]*(dejaJoue|portee|papierSombre)').hasMatch(f.readAsStringSync()),
        isFalse,
        reason: f.path,
      );
    }
  });

  test('DES-12 chaque composant du tableau a un seul widget public', () {
    final board = readme.split('## Un composant, un widget')[1].split('## Traduire')[0];
    final widgets = RegExp(
      r'^\| `[^|]+\| `(\w+)` \|',
      multiLine: true,
    ).allMatches(board).map((m) => m[1]!).toSet();
    expect(widgets.length, greaterThanOrEqualTo(22));
    final code = sources('lib').map((f) => f.readAsStringSync()).join('\n');
    for (final w in widgets) {
      final className = RegExp('^class $w extends (Stateless|Stateful)Widget', multiLine: true);
      expect(className.allMatches(code), hasLength(1), reason: w);
    }
  });

  test('DES-14 la galerie montre tous les composants et reste hors de l’app', () {
    String fileNameOf(String w) =>
        w.replaceAllMapped(RegExp('(?<=.)[A-Z]'), (m) => '_${m[0]}').toLowerCase();
    final board = readme.split('## Un composant, un widget')[1].split('## Traduire')[0];
    for (final m in RegExp(r'^\| `[^|]+\| `(\w+)` \|', multiLine: true).allMatches(board)) {
      expect(gallery, contains(fileNameOf(m[1]!)));
    }
    for (final f in [...sources('lib'), ...sources('../../app/lib')]) {
      expect(f.readAsStringSync(), isNot(contains('gallery')), reason: f.path);
    }
  });
}
