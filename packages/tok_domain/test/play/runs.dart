import 'dart:convert';
import 'dart:io';

import 'package:tok_domain/tok_domain.dart';

class FakeClock implements Clock {
  @override
  Duration now = const Duration(hours: 3);

  void advance(int ms) => now += Duration(milliseconds: ms);
}

/// L'Ode à la joie, telle que l'atelier l'a préparée.
Piece readOde() {
  final json = jsonDecode(
    File('../../app/assets/morceaux/ode-a-la-joie/morceau.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  Iterable<Map<String, dynamic>> list(String clef) =>
      (json[clef] as List<dynamic>).cast<Map<String, dynamic>>();
  return Piece(
    title: 'Ode à la joie',
    composer: '',
    tempo: Tempo(json['tempo'] as num),
    measures: [
      for (final m in list('mesures'))
        Measure(
          number: m['numero'] as int,
          start: Beat(m['debut'] as num),
          duration: Beat(m['duree'] as num),
        ),
    ],
    notes: [
      for (final n in list('notes'))
        Note(
          id: NoteId(n['id'] as String),
          pitch: Pitch(n['midi'] as int),
          hand: n['main'] == 'droite' ? Hand.right : Hand.left,
          measure: n['mesure'] as int,
          start: Beat(n['debut'] as num),
          duration: Beat(n['duree'] as num),
        ),
    ],
  );
}

Piece smallPiece(List<Note> notes, {int measures = 1, double tempo = 60}) => Piece(
  title: 'Essai',
  composer: '',
  tempo: Tempo(tempo),
  measures: [
    for (var i = 0; i < measures; i++)
      Measure(number: i + 1, start: Beat(i * 4), duration: Beat(4)),
  ],
  notes: notes,
);

Note note(
  String id,
  int midi,
  double start, {
  double duration = 1,
  Hand hand = Hand.right,
  bool grace = false,
  double? resonance,
}) => Note(
  id: NoteId(id),
  pitch: Pitch(midi),
  hand: hand,
  measure: start ~/ 4 + 1,
  start: Beat(start),
  duration: Beat(duration),
  resonance: resonance == null ? null : Beat(resonance),
  grace: grace,
);

/// Une touche jouée, en millisecondes après le départ de la séance.
typedef PianoKey = (int ms, int midi);

/// Une séance et tout ce qu'elle a dit.
class Run {
  Run(this.piece, SessionRequest request) {
    session = Session(piece, request, clock);
    log.addAll(session.start());
  }

  final Piece piece;
  final clock = FakeClock();
  final log = <GameEvent>[];
  late final Session session;
  int _ms = 0;

  List<T> told<T extends GameEvent>() => log.whereType<T>().toList();
  Result? get result => told<SessionFinished>().single.result;

  /// Laisse passer le temps, image par image.
  void wait(int ms) {
    for (var remaining = ms; remaining > 0; remaining -= 16) {
      clock.advance(remaining < 16 ? remaining : 16);
      log.addAll(session.advance());
    }
    _ms += ms;
  }

  void play(int midi, [Force force = Force.average]) =>
      log.addAll(session.play(Pitch(midi), force));

  /// Rejoue une partie enregistrée, puis laisse finir.
  void replay(List<PianoKey> keys, {int end = 5000}) {
    for (final (ms, midi) in keys) {
      wait(ms - _ms);
      play(midi);
    }
    wait(end);
  }

  /// La partie parfaite d'une prise : chaque note à son heure, décompte compris.
  List<PianoKey> perfectRun({int latency = 0}) {
    final d = session.request;
    final tempo = d.speed.de(piece.tempo);
    final initial = d.passage.start.value - (d.countIn ? 4 : 0);
    return [
      for (final n in piece.notesOf(d.passage))
        if (d.hands.includes(n.hand))
          (tempo.duration(Beat(n.start.value - initial)).inMilliseconds + latency, n.pitch.midi),
    ];
  }
}
