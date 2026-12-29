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
  FakePieces(this.piece, {this.before});
  OpenedPiece piece;

  /// What undoing the correction brings back.
  final OpenedPiece? before;
  @override
  Future<ImportFailure?> undoCorrection(PieceId id) async {
    if (before == null) return const ImportFailure(FailureReason.unreadable);
    piece = before!;
    return null;
  }

  @override
  Future<OpenedPiece?> open(PieceId id) async => id == piece.id ? piece : null;
  @override
  Future<void> rename(PieceId id, {required String title, required String composer}) async =>
      names = (title, composer);
  (String, String)? names;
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
  Take take(int score, {int passage = 1, PlayedHands hands = PlayedHands.right}) => Take(
    passage: passage,
    score: Score(score),
    hands: hands,
    speed: Speed.initial,
    velocities: [Force.average],
  );

  test('PRO-02 an equal or better take is kept, a worse one is not', () async {
    final repository = FakeProgress();
    final open = OpenPiece(FakePieces(ode), repository);
    final engrave = EngraveTake(repository, FixedCalendar());
    expect(await open(const PieceId('absent')), isNull);
    for (final (score, kept, best) in [(90, 1, null), (90, 2, null), (85, 2, 90)]) {
      final desk = (await open(ode.id))!;
      final engraving = engrave(desk, take(score));
      expect(repository.kept, hasLength(kept));
      expect(engraving.best?.score.value, best);
    }
    expect(repository.last, ode.id);
    // With another hand, a lower take is kept as well.
    final left = engrave((await open(ode.id))!, take(80, hands: PlayedHands.left));
    expect((repository.kept.length, left.best?.score.value), (3, 90));
  });

  test('CTL-09 undoing a correction erases the take of its passage, and only that one', () async {
    OpenedPiece piece({required int pitch, required double length}) => OpenedPiece(
      id: const PieceId('valse'),
      piece: Piece(
        title: 'Valse',
        composer: '',
        tempo: Tempo(100),
        measures: [
          Measure(number: 1, start: Beat.zero, duration: Beat(length)),
          for (var m = 2; m <= 5; m++)
            Measure(number: m, start: Beat(length + 4 * (m - 2)), duration: Beat(4)),
        ],
        notes: [
          note.copy(),
          Note(
            id: NoteId('b'),
            pitch: Pitch(pitch),
            hand: Hand.right,
            measure: 1,
            start: Beat(1),
            duration: Beat(1),
          ),
          // The second passage: only its place in the piece changes.
          Note(
            id: NoteId('c'),
            pitch: Pitch(67),
            hand: Hand.right,
            measure: 5,
            start: Beat(length + 12),
            duration: Beat(1),
          ),
        ],
      ),
      drawings: const PieceDrawings(),
    );
    final corrected = piece(pitch: 64, length: 4);
    final date = DateTime(2026, 12, 29);
    final disc = Disc(2, [Groove(take(90), date), Groove(take(85, passage: 2), date)]);

    final repository = FakeProgress()..kept.add(disc);
    final before = piece(pitch: 62, length: 3);
    expect(
      await CorrectMeasure(FakePieces(corrected, before: before), repository).cancel(corrected),
      isNull,
    );
    expect(repository.kept.last.grooves.keys, [2]);

    // Nothing is erased when undoing fails.
    final untouched = FakeProgress()..kept.add(disc);
    expect(await CorrectMeasure(FakePieces(corrected), untouched).cancel(corrected), isNotNull);
    expect(untouched.kept, [disc]);
  });

  test('REP-09 a new name is tidied, and an empty title keeps the former one', () async {
    const card = PieceCard(
      id: PieceId('valse'),
      title: 'Valse',
      composer: '',
      measures: 1,
      passages: 1,
      hands: 1,
    );
    final pieces = FakePieces(ode);
    await RenamePiece(pieces)(card, title: ' Grande valse ', composer: ' Chopin ');
    expect(pieces.names, ('Grande valse', 'Chopin'));
    await RenamePiece(pieces)(card, title: '  ', composer: '');
    expect(pieces.names, ('Valse', ''));
  });

  test('PRO-06 a zero time is not written', () async {
    final repository = FakeProgress();
    final count = CountPlayTime(repository, FixedCalendar());
    await count(Duration.zero);
    await count(const Duration(seconds: 3));
    expect(repository.time_.inSeconds, 3);
  });

  test('MAT-09 Tok sounds its part, and the metronome only if wanted', () {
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

  test('MAT-04 what the user plays sounds at once, pedal included', () {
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
