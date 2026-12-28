import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_design/tok_design.dart';

void main() {
  test('DES-05 les touches tombent au bon endroit, noires comprises', () {
    final g = GeometrieClavier.de(PlageDeTouches.complete, 1440);
    expect(g.largeurBlanche, 40);
    expect(g.centre(36), 20);
    expect(g.centre(37), 40);
    expect(g.centre(60), 14 * 40 + 20);
    expect(PlageDeTouches.complete.derniere, 96);
    expect(PlageDeTouches.entre(21, 108).nombre, 52);
  });

  test('DES-05 la touche sous la souris est la bonne', () {
    final g = GeometrieClavier.de(PlageDeTouches.complete, 1440);
    for (final midi in [36, 40, 60, 61, 70, 96]) {
      final haut = estToucheNoire(midi) ? 60.0 : 170.0;
      expect(g.toucheSous(Offset(g.centre(midi), haut), 122), midi);
    }
  });

  test('DES-06 le zoom montre au moins 15 touches et reste dans le clavier', () {
    final passage = PlageDeTouches.autour([60, 62, 64, 65, 67]);
    expect(passage.nombre, 15);
    expect(passage.contient(60) && passage.contient(67), isTrue);
    expect(PlageDeTouches.autour([36]).premiere, 36);
    expect(PlageDeTouches.autour([96]).derniere, 96);
    final large = PlageDeTouches.autour([40, 84]);
    expect(large.nombre, greaterThan(15));
    expect(large.contient(40) && large.contient(84), isTrue);
    expect(PlageDeTouches.autour(const []), PlageDeTouches.complete);
  });

  test('DES-07 sur un petit clavier, les étiquettes prennent les touches disponibles', () {
    const petit = PlageDeTouches(48, 15);
    final placees = petit.placer([40, 47, 53, 60, 67, 74]);
    expect(placees.toSet(), hasLength(6));
    expect(placees.every((t) => petit.contient(t) && !estToucheNoire(t)), isTrue);
    expect(PlageDeTouches.complete.placer([40, 74]), [40, 74]);
  });

  test('DES-03 le lecteur de chemins suit les commandes SVG', () {
    Rect boite(String d) => lireCheminSvg(d).getBounds();
    expect(boite('M10 10H30V40L10 40Z'), const Rect.fromLTRB(10, 10, 30, 40));
    expect(boite('m10 10h20v30l-20 0z'), const Rect.fromLTRB(10, 10, 30, 40));
    expect(boite('M0 0 10 0 10 5'), const Rect.fromLTRB(0, 0, 10, 5));
    expect(boite('M1.5.5l-1-.5'), const Rect.fromLTRB(0.5, 0, 1.5, 0.5));
    expect(boite('M0 0A5 5 0 0 1 10 0').top, closeTo(-5, 0.01));
    expect(lireCheminSvg('M0 0C0 10 10 10 10 0S20 -10 20 0').contains(const Offset(5, 5)), isTrue);
    expect(lireCheminSvg('M0 0Q5 10 10 0T20 0').getBounds().right, 20);
    // Après Z, on repart du début du tracé.
    expect(boite('M10 10h10v10zl5 0').left, 10);
    for (final faux in ['10 10', 'M10', 'M 10 L']) {
      expect(() => lireCheminSvg(faux), throwsFormatException);
    }
  });
}
