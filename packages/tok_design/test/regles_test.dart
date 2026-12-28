import 'dart:io';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_design/tok_design.dart';

import 'galerie/galerie.dart';

Iterable<File> sources(String dossier) =>
    Directory(dossier)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

double contraste(Color a, Color b) {
  final (la, lb) = (a.computeLuminance(), b.computeLuminance());
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  final readme = File('../../docs/design/README.md').readAsStringSync();

  test('DES-01 les tons du design sont là, et aucune autre couleur', () {
    final attendus = {
      ...RegExp(r'\| `#([0-9A-F]{6})` \|').allMatches(readme).map((m) => m[1]!),
      ...RegExp(r'sillons `#([0-9A-F]{6})`').allMatches(readme).map((m) => m[1]!),
    };
    final tons = File('lib/src/base/tons.dart').readAsStringSync();
    final ecrits = RegExp(r'Color\(0xFF([0-9A-F]{6})\)').allMatches(tons).map((m) => m[1]!).toSet();
    expect(ecrits, attendus);
    expect(ecrits, hasLength(10));

    final couleur = RegExp(r'\bColor\(|Color\.from|Colors\.|\.withValues|\.withOpacity');
    for (final f in [...sources('lib'), ...sources('../../app/lib')]) {
      if (f.path.endsWith('tons.dart')) continue;
      expect(couleur.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  test('DES-02 les styles de texte prennent les deux polices de la marque', () {
    for (final style in [Typo.titre(Typo.tailleTitreEcran), Typo.titre()]) {
      expect(style.fontFamily, contains('Bricolage Grotesque'));
      expect(style.fontWeight, FontWeight.w800);
    }
    expect(Typo.titre(100).letterSpacing, closeTo(-3.5, 0.001));
    for (final style in [Typo.corps(), Typo.note(), Typo.action()]) {
      expect(style.fontFamily, contains('Onest'));
      expect(style.fontSize, inInclusiveRange(15, 20));
    }
  });

  test('DES-11 chaque couple texte et fond a un contraste d’au moins 4,5', () {
    for (final (texte, fond) in [
      (Tons.encre, Tons.papier),
      (Tons.encre, Tons.papierClair),
      (Tons.encre, Tons.papierSombre),
      (Tons.encre, Tons.toucheEteinte),
      (Tons.texteDoux, Tons.papier),
      (Tons.texteDoux, Tons.papierClair),
      (Tons.papier, Tons.encre),
      (Tons.papier, Tons.sillon),
    ]) {
      expect(contraste(texte, fond), greaterThanOrEqualTo(4.5), reason: '$texte sur $fond');
    }
    // Les tons trop pâles ne servent jamais à écrire.
    for (final f in sources('lib').where((f) => !f.path.endsWith('tons.dart'))) {
      expect(
        RegExp(r'Typo\.\w+\([^)]*(dejaJoue|portee|papierSombre)').hasMatch(f.readAsStringSync()),
        isFalse,
        reason: f.path,
      );
    }
  });

  test('DES-12 chaque composant du tableau a un seul widget public', () {
    final tableau = readme.split('## Un composant, un widget')[1].split('## Traduire')[0];
    final widgets = RegExp(
      r'^\| `[^|]+\| `(\w+)` \|',
      multiLine: true,
    ).allMatches(tableau).map((m) => m[1]!).toSet();
    expect(widgets.length, greaterThanOrEqualTo(22));
    final code = sources('lib').map((f) => f.readAsStringSync()).join('\n');
    for (final w in widgets.difference({'PartitionDessinee'})) {
      final classe = RegExp('^class $w extends (Stateless|Stateful)Widget', multiLine: true);
      expect(classe.allMatches(code), hasLength(1), reason: w);
    }
  });

  test('DES-14 la galerie montre tous les composants et reste hors de l’app', () {
    String nomDeFichier(String w) =>
        w.replaceAllMapped(RegExp('(?<=.)[A-Z]'), (m) => '_${m[0]}').toLowerCase();
    final tableau = readme.split('## Un composant, un widget')[1].split('## Traduire')[0];
    for (final m in RegExp(r'^\| `[^|]+\| `(\w+)` \|', multiLine: true).allMatches(tableau)) {
      if (m[1] == 'PartitionDessinee') continue;
      expect(galerie, contains(nomDeFichier(m[1]!)));
    }
    for (final f in [...sources('lib'), ...sources('../../app/lib')]) {
      expect(f.readAsStringSync(), isNot(contains('galerie')), reason: f.path);
    }
  });
}
