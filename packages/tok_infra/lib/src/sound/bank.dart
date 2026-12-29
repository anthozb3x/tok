import 'dart:math';

import 'package:meta/meta.dart';
import 'package:tok_domain/tok_domain.dart';

/// Un son enregistré, et comment le jouer pour obtenir une note.
@immutable
class Sample {
  const Sample(this.file, this.speed, this.volume);
  final String file;

  /// Un son lu plus vite est plus aigu.
  final double speed;
  final double volume;
}

/// La banque fabriquée par `outils/sons.py` : une note sur trois, quatre niveaux de force.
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

  /// La note enregistrée la plus proche, à la bonne force.
  static Sample choose(Pitch pitch, Force force) {
    final rank = ((pitch.midi - _low) / _gap).round().clamp(0, (_high - _low) ~/ _gap);
    final midi = _low + rank * _gap;
    final layer = (force.value * _layers).ceil().clamp(1, _layers);
    // Dans une couche, le volume continue de suivre la force.
    final inLayer = (force.value * _layers - (layer - 1)).clamp(0.0, 1.0);
    return Sample(
      '${midi}_$layer',
      pow(2, (pitch.midi - midi) / 12).toDouble(),
      0.7 + 0.3 * inLayer,
    );
  }
}
