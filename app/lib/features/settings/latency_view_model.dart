import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_domain/tok_domain.dart';

import '../services.dart';

sealed class LatencyState {
  const LatencyState();
}

final class UnknownLatency extends LatencyState {
  const UnknownLatency();
}

final class ExpectedLatency extends LatencyState {
  const ExpectedLatency();
}

final class MeasuredLatency extends LatencyState {
  const MeasuredLatency(this.duration);
  final Duration duration;
}

final latencyProvider = NotifierProvider.autoDispose<LatencyViewModel, LatencyState>(
  LatencyViewModel.new,
);

/// Measures the time between a key and its departure for the sound card. The sound leaves
/// before this ViewModel receives the note: the measured gap includes it.
class LatencyViewModel extends Notifier<LatencyState> {
  @override
  LatencyState build() {
    final subscription = ref.read(noteSourceProvider).gestures.listen(_receive);
    ref.onDispose(subscription.cancel);
    return const UnknownLatency();
  }

  void measure() => state = const ExpectedLatency();

  void _receive(Gesture gesture) {
    if (state is! ExpectedLatency || gesture is! NotePlayed || !gesture.pressed) return;
    final path = ref.read(clockProvider).now - gesture.time;
    state = MeasuredLatency(path + ref.read(soundOutputProvider).buffer);
  }
}
