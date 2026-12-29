import 'package:test/test.dart';
import 'package:tok_domain/tok_domain.dart';

import '../play/runs.dart';

void main() {
  Doubt doubt(int measure, {DoubtKind kind = DoubtKind.rhythm}) =>
      Doubt(kind: kind, measure: measure, hand: Hand.right);
  final ode = readOde();

  test('CTL-04 a doubt is to check, confirmed or corrected', () {
    final checkup = Checkup([doubt(2), doubt(6)]);
    expect(checkup.toVerify, hasLength(2));
    final confirmed = checkup.confirm(checkup.doubts.first);
    expect(confirmed.doubts.map((d) => d.status), [DoubtStatus.confirmed, DoubtStatus.toVerify]);
    expect(confirmed.toVerify.single.measure, 6);
  });

  test('CTL-05 a doubt to check holds back its passage, and only that one', () {
    final checkup = Checkup([doubt(6)]);
    expect([for (final p in ode.passages) checkup.holds(p)?.measure], [null, 6, null, null]);
    final p = Run(
      ode,
      SessionRequest(passage: ode.passages[1], mode: Mode.take, wait: false, engravable: false),
    );
    p.replay(p.perfectRun());
    expect(p.result!.score.value, 100);
    expect(p.told<PassageEngraved>(), isEmpty);
  });

  test('CTL-10 reporting the same measure twice makes a single doubt', () {
    var checkup = const Checkup().report(6, Hand.right).report(6, Hand.right);
    expect(checkup.doubts, hasLength(1));
    checkup = checkup.confirm(checkup.doubts.single).report(6, Hand.right);
    expect(checkup.toVerify, hasLength(1));
    expect(checkup.report(2, Hand.left).doubts.first.measure, 2);
  });

  test('CTL-07 the draft shifts what follows and remembers the edits', () {
    var b = Draft.of(ode, measure: 6, hand: Hand.right, note: NoteId('n27'));
    List<(String, int?, double, double)> notes() => [
      for (final n in b.notes) (n.id.value, n.pitch?.midi, n.start.value, n.duration.value),
    ];
    expect((b.chosen, b.filled.value, b.change), (2, 4, false));
    b = b.changeDuration(Beat.half);
    expect(notes().skip(2), [('n27', 64, 2, 0.5), ('n28', 62, 2.5, 1)]);
    b = b.add().changePitch(Pitch(60));
    expect(notes().map((n) => (n.$2, n.$3)), [(67, 0), (65, 1), (64, 2), (60, 2.5), (62, 3)]);
    b = b.putRest();
    expect(b.note!.pitch, isNull);
    b = b.delete();
    expect(b.notes, hasLength(4));
    expect(b.gestures, hasLength(5));
    expect(b.previous!.notes, hasLength(5));
    // Nothing changes: no extra edit.
    expect(b.changeDuration(b.note!.duration).gestures, hasLength(5));
  });

  test('CTL-07 a chord changes duration as one block', () {
    final chord = smallPiece([note('a', 60, 0), note('b', 64, 0), note('c', 67, 1)]);
    var b = Draft.of(chord, measure: 1, hand: Hand.right).changeDuration(Beat.two);
    expect(b.notes.map((n) => (n.start.value, n.duration.value)), [(0, 2), (0, 2), (2, 1)]);
    b = b.delete();
    expect(b.notes.map((n) => n.start.value), [0, 2]);
  });
}
