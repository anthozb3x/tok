import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domain/tok_domain.dart';
import 'package:tok_infra/src/files/saved_names.dart';

void main() {
  test('PRO-05 REG-08 the names in saved files never change, and each value has one', () {
    expect(savedHand.values, ['droite', 'gauche']);
    expect(savedPlayedHands.values, ['droite', 'gauche', 'lesDeux']);
    expect(savedNoteNames.values, ['francais', 'anglais', 'aucun']);
    expect(savedDoubtKind.values, ['rythme', 'alteration', 'signale']);
    expect(savedDoubtStatus.values, ['a_verifier', 'validee', 'corrigee']);
    expect(savedHand.keys, Hand.values);
    expect(savedPlayedHands.keys, PlayedHands.values);
    expect(savedNoteNames.keys, NoteNames.values);
    expect(savedDoubtKind.keys, DoubtKind.values);
    expect(savedDoubtStatus.keys, DoubtStatus.values);
    expect(savedFailureReason.keys, FailureReason.values);
    expect(savedPlayedHands.read('lesDeux'), PlayedHands.both);
    expect(savedPlayedHands.read('inconnu'), isNull);
  });
}
