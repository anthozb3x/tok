import 'package:test/test.dart';
import 'package:tok_domaine/tok_domaine.dart';

void main() {
  test('MAJ-02 les versions se comparent nombre par nombre', () {
    final rangees = ['0.1.0', 'v0.2.0', '0.2.1', '0.10.0', '1.0.0'].map((t) => Version.lire(t)!);
    expect(
      [...rangees]
        ..shuffle()
        ..sort(),
      rangees,
    );
    expect(Version.lire('v0.2.0'), Version.lire('0.2.0'));
    for (final faux in ['', '1.0', '1.0.0-essai', 'v1.0.0.0', 'derniere']) {
      expect(Version.lire(faux), isNull, reason: faux);
    }
  });
}
