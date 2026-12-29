import 'package:test/test.dart';
import 'package:tok_domain/tok_domain.dart';

class FakeSound implements SoundOutput {
  final gestures = <String>[];
  int _voice = 0;

  @override
  Voice? play(Pitch pitch, Force force) {
    gestures.add('joue ${pitch.midi}');
    return Voice(++_voice);
  }

  @override
  void release(Voice voice) => gestures.add('éteint ${voice.id}');
  @override
  void beat({required bool first}) => gestures.add(first ? 'tic' : 'tac');
  @override
  Future<SoundState> prepare() async => SoundState.ready;
  @override
  void adjust(double volume) {}
  @override
  Duration get buffer => Duration.zero;
  @override
  List<String> get outputs => const [];
  @override
  Future<void> chooseOutput(String? name) async {}
  @override
  Future<void> close() async {}
}

void main() {
  final (do_, mi) = (Pitch(60), Pitch(64));
  late FakeSound sound;
  late Instrument instrument;
  setUp(() => instrument = Instrument(sound = FakeSound()));

  test('MAT-04 la pédale garde les notes jusqu’à ce qu’on la lâche', () {
    instrument
      ..pedal(pressed: true)
      ..press(do_, Force.average)
      ..release(do_)
      ..press(mi, Force.average);
    expect(sound.gestures, ['joue 60', 'joue 64']);
    // La touche encore enfoncée continue de sonner.
    instrument.pedal(pressed: false);
    expect(sound.gestures.last, 'éteint 1');
    expect(sound.gestures, hasLength(3));
    instrument.release(mi);
    expect(sound.gestures.last, 'éteint 2');
  });

  test('MAT-06 une partie enregistrée se rejoue à son heure', () async {
    const ms = Duration(milliseconds: 1);
    final source = RecordedRun([
      NotePlayed(ms * 20, do_, Force.average, pressed: true),
      NotePlayed.released(ms * 60, do_),
    ]);
    final received = <Gesture>[];
    final merged = MergedSources([source, RecordedRun(const [])]);
    merged.gestures.listen(received.add);
    source.launch();
    expect(received, isEmpty);
    await Future<void>.delayed(ms * 40);
    expect(received.map((g) => (g as NotePlayed).pressed), [true]);
    await Future<void>.delayed(ms * 60);
    expect(received.map((g) => (g as NotePlayed).pressed), [true, false]);
    await merged.close();
  });

  test('MAT-08 relâcher éteint la note, et la rejouer éteint l’ancienne', () {
    instrument
      ..press(do_, Force.average)
      ..press(do_, Force.average)
      ..release(do_);
    expect(sound.gestures, ['joue 60', 'éteint 1', 'joue 60', 'éteint 2']);
  });

  test('MAT-09 avec « Mon piano », Tok joue seulement sa part et le métronome', () {
    instrument.playerSound = false;
    instrument
      ..press(do_, Force.average)
      ..release(do_)
      ..playedTok(mi, Force.soft)
      ..beat(first: true)
      ..releasedTok(mi);
    expect(sound.gestures, ['joue 64', 'tic', 'éteint 1']);
  });

  test('MAT-01 un clavier a une étendue d’au moins deux octaves', () {
    expect(KeyboardRange.complete.keys, 61);
    expect(KeyboardRange(Pitch(21), Pitch(108)).includes(Pitch(108)), isTrue);
    expect(KeyboardRange.complete.includes(Pitch(35)), isFalse);
    expect(() => KeyboardRange(do_, mi), throwsArgumentError);
  });
}
