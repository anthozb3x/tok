import 'dart:async';

import 'package:test/test.dart';
import 'package:tok_application/tok_application.dart';
import 'package:tok_domain/tok_domain.dart';

class FakeSound implements SoundOutput {
  final gestures = <String>[];
  @override
  Voice? play(Pitch h, Force f) {
    gestures.add('${h.midi} à ${f.value}');
    return Voice(gestures.length);
  }

  @override
  void release(Voice voice) => gestures.add('fin');
  @override
  void beat({required bool first}) => gestures.add('clic');
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakeProgress implements ProgressRepository {
  final kept = <Disc>[];
  Duration time_ = Duration.zero;
  PieceId? last;
  @override
  Future<Disc> read(PieceId id, {required int passages}) async => kept.lastOrNull ?? Disc(passages);
  @override
  Future<void> keep(PieceId id, Disc disc) async => kept.add(disc);
  @override
  Future<void> holdLast(PieceId id) async => last = id;
  @override
  Future<void> addTime(DateTime date, Duration duration) async => time_ += duration;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FakePieces implements PieceRepository {
  FakePieces(this.piece);
  final OpenedPiece piece;
  @override
  Future<OpenedPiece?> open(PieceId id) async => id == piece.id ? piece : null;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class FixedCalendar implements Calendar {
  @override
  DateTime get today => DateTime(2026, 12, 29);
}

class FakeSource implements NoteSource {
  final review = StreamController<Gesture>.broadcast(sync: true);
  @override
  Stream<Gesture> get gestures => review.stream;
}

void main() {
  final note = Note(
    id: NoteId('a'),
    pitch: Pitch(60),
    hand: Hand.right,
    measure: 1,
    start: Beat.zero,
    duration: Beat(1),
  );
  final ode = OpenedPiece(
    id: const PieceId('valse'),
    piece: Piece(
      title: 'Valse',
      composer: '',
      tempo: Tempo(100),
      measures: [Measure(number: 1, start: Beat.zero, duration: Beat(4))],
      notes: [note],
    ),
    drawings: const PieceDrawings(),
  );
  Take take(int score) => Take(
    passage: 1,
    score: Score(score),
    hands: PlayedHands.right,
    speed: Speed.initial,
    velocities: [Force.average],
  );

  test('PRO-02 une prise égale ou meilleure est gardée, une moins bonne non', () async {
    final repository = FakeProgress();
    final open = OpenPiece(FakePieces(ode), repository);
    final engrave = EngraveTake(repository, FixedCalendar());
    expect(await open(const PieceId('absent')), isNull);
    for (final (score, kept, best) in [(90, 1, null), (90, 2, null), (85, 2, 90)]) {
      final desk = (await open(ode.id))!;
      final engraving = await engrave(desk, take(score));
      expect(repository.kept, hasLength(kept));
      expect(engraving.best?.score.value, best);
    }
    expect(repository.last, ode.id);
  });

  test('PRO-06 un temps nul ne s’écrit pas', () async {
    final repository = FakeProgress();
    final count = CountPlayTime(repository, FixedCalendar());
    await count(Duration.zero);
    await count(const Duration(seconds: 3));
    expect(repository.time_.inSeconds, 3);
  });

  test('MAT-09 Tok fait sonner sa part, et le métronome seulement si on le veut', () {
    final sound = FakeSound();
    final ring = PlayNotes(Instrument(sound));
    const beats = MetronomeBeat(first: true);
    const countIn = MetronomeBeat(first: false, countIn: 2);
    ring([TokPlayed(note), beats, countIn, TokReleased(note)], metronome: false);
    expect(sound.gestures, ['60 à 0.45', 'clic', 'fin']);
    sound.gestures.clear();
    ring([TokPlayed(note), beats], metronome: true, velocities: {note.id: Force(1)});
    expect(sound.gestures, ['60 à 1.0', 'clic']);
  });

  test('MAT-04 ce que joue l’utilisateur sonne aussitôt, pédale comprise', () {
    final sound = FakeSound();
    final source = FakeSource();
    ListenToPlayer(source, Instrument(sound));
    source.review
      ..add(const PedalPlayed(Duration.zero, pressed: true))
      ..add(NotePlayed(Duration.zero, Pitch(60), Force(1), pressed: true))
      ..add(NotePlayed.released(Duration.zero, Pitch(60)));
    expect(sound.gestures, ['60 à 1.0']);
    source.review.add(const PedalPlayed(Duration.zero, pressed: false));
    expect(sound.gestures, ['60 à 1.0', 'fin']);
  });
}
