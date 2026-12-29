import 'package:test/test.dart';
import 'package:tok_domain/tok_domain.dart';

void main() {
  test('MAJ-02 les versions se comparent nombre par nombre', () {
    final rows = ['0.1.0', 'v0.2.0', '0.2.1', '0.10.0', '1.0.0'].map((t) => Version.read(t)!);
    expect(
      [...rows]
        ..shuffle()
        ..sort(),
      rows,
    );
    expect(Version.read('v0.2.0'), Version.read('0.2.0'));
    for (final fake in ['', '1.0', '1.0.0-essai', 'v1.0.0.0', 'derniere']) {
      expect(Version.read(fake), isNull, reason: fake);
    }
  });
}
