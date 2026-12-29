import 'dart:math';

import 'package:meta/meta.dart';
import 'package:tok_domain/tok_domain.dart';

/// A recorded sound, and how to play it to get a note.
@immutable
class Sample {
  const Sample(this.file, this.speed, this.volume);
  final String file;

  /// A sound read faster is higher.
  final double speed;
  final double volume;
}

/// The bank made by `tools/sounds.py`: one note out of three, four levels of force.
abstract final class SampleBank {
  static const _low = 21;
  static const _high = 108;
  static const _gap = 3;
  static const _layers = 4;

  static const downbeat = 'tic';
  static const otherTime = 'tac';

  static final files = [
    for (var midi = _low; midi <= _high; midi += _gap)
      for (var layer = 1; layer <= _layers; layer++) '${midi}_$layer',
    downbeat,
    otherTime,
  ];

  /// The closest recorded note, with the right force.
  static Sample choose(Pitch pitch, Force force) {
    final rank = ((pitch.midi - _low) / _gap).round().clamp(0, (_high - _low) ~/ _gap);
    final midi = _low + rank * _gap;
    final layer = (force.value * _layers).ceil().clamp(1, _layers);
    // Within a layer, the volume keeps following the force.
    final inLayer = (force.value * _layers - (layer - 1)).clamp(0.0, 1.0);
    return Sample(
      '${midi}_$layer',
      pow(2, (pitch.midi - midi) / 12).toDouble(),
      0.7 + 0.3 * inLayer,
    );
  }
}
