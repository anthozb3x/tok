import 'dart:async';

import 'gestures.dart';

/// Rejoue des gestes à leur heure, comptée depuis [lancer]. Sert aux tests et aux démonstrations.
class RecordedRun implements NoteSource {
  RecordedRun(this.run);

  final List<Gesture> run;
  final _gestures = StreamController<Gesture>.broadcast(sync: true);
  final _waiting = <Timer>[];

  @override
  Stream<Gesture> get gestures => _gestures.stream;

  void launch() {
    stop();
    for (final gesture in run) {
      _waiting.add(Timer(gesture.time, () => _gestures.add(gesture)));
    }
  }

  void stop() {
    for (final waiting in _waiting) {
      waiting.cancel();
    }
    _waiting.clear();
  }
}

/// Plusieurs sources écoutées comme une seule.
class MergedSources implements NoteSource {
  MergedSources(List<NoteSource> sources) {
    for (final source in sources) {
      _subscriptions.add(source.gestures.listen(_gestures.add));
    }
  }

  final _gestures = StreamController<Gesture>.broadcast(sync: true);
  final _subscriptions = <StreamSubscription<Gesture>>[];

  @override
  Stream<Gesture> get gestures => _gestures.stream;

  Future<void> close() async {
    for (final a in _subscriptions) {
      await a.cancel();
    }
    await _gestures.close();
  }
}
