import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_design/tok_design.dart';

void main() {
  test('DES-05 les touches tombent au bon endroit, noires comprises', () {
    final g = KeyboardGeometry.de(KeySpan.complete, 1440);
    expect(g.whiteWidth, 40);
    expect(g.center(36), 20);
    expect(g.center(37), 40);
    expect(g.center(60), 14 * 40 + 20);
    expect(KeySpan.complete.last, 96);
    expect(KeySpan.between(21, 108).number, 52);
  });

  test('DES-05 la touche sous la souris est la bonne', () {
    final g = KeyboardGeometry.de(KeySpan.complete, 1440);
    for (final midi in [36, 40, 60, 61, 70, 96]) {
      final top = isBlackKey(midi) ? 60.0 : 170.0;
      expect(g.keyUnder(Offset(g.center(midi), top), 122), midi);
    }
  });

  test('DES-06 le zoom montre au moins 15 touches et reste dans le clavier', () {
    final passage = KeySpan.around([60, 62, 64, 65, 67]);
    expect(passage.number, 15);
    expect(passage.contains(60) && passage.contains(67), isTrue);
    expect(KeySpan.around([36]).first, 36);
    expect(KeySpan.around([96]).last, 96);
    final large = KeySpan.around([40, 84]);
    expect(large.number, greaterThan(15));
    expect(large.contains(40) && large.contains(84), isTrue);
    expect(KeySpan.around(const []), KeySpan.complete);
  });

  test('DES-07 sur un petit clavier, les étiquettes prennent les touches disponibles', () {
    const small = KeySpan(48, 15);
    final placed = small.place([40, 47, 53, 60, 67, 74]);
    expect(placed.toSet(), hasLength(6));
    expect(placed.every((t) => small.contains(t) && !isBlackKey(t)), isTrue);
    expect(KeySpan.complete.place([40, 74]), [40, 74]);
  });

  test('DES-03 le lecteur de chemins suit les commandes SVG', () {
    Rect box(String d) => readSvgPath(d).getBounds();
    expect(box('M10 10H30V40L10 40Z'), const Rect.fromLTRB(10, 10, 30, 40));
    expect(box('m10 10h20v30l-20 0z'), const Rect.fromLTRB(10, 10, 30, 40));
    expect(box('M0 0 10 0 10 5'), const Rect.fromLTRB(0, 0, 10, 5));
    expect(box('M1.5.5l-1-.5'), const Rect.fromLTRB(0.5, 0, 1.5, 0.5));
    expect(box('M0 0A5 5 0 0 1 10 0').top, closeTo(-5, 0.01));
    expect(readSvgPath('M0 0C0 10 10 10 10 0S20 -10 20 0').contains(const Offset(5, 5)), isTrue);
    expect(readSvgPath('M0 0Q5 10 10 0T20 0').getBounds().right, 20);
    // Après Z, on repart du début du tracé.
    expect(box('M10 10h10v10zl5 0').left, 10);
    for (final fake in ['10 10', 'M10', 'M 10 L']) {
      expect(() => readSvgPath(fake), throwsFormatException);
    }
  });
}
