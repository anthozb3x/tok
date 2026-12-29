import 'dart:async';

import 'gestures.dart';

/// Replays gestures at their time, counted from [launch]. For tests and demos.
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

/// Several sources listened to as one.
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
