import 'package:flutter/widgets.dart';

import '../base/tones.dart';
import 'drawn_disc.dart';

/// Two discs and a bridge: Tok's glasses. [progress] traces their frame.
class Glasses extends StatelessWidget {
  const Glasses({super.key, this.progress});

  /// The progress of a download, from 0 to 1.
  final double? progress;

  static const _glass = 200.0;
  static const _groove = [0.3, 0.8, 0.5, 0.9, 0.4, 0.7, 0.6, 1.0, 0.2, 0.75];

  @override
  Widget build(BuildContext context) {
    // Each lens shows half of the progress.
    Widget glass(double part) => DrawnDisc(
      size: _glass,
      grooves: [
        [for (final (i, f) in _groove.indexed) i < part * _groove.length ? f : 0.0],
        null,
        null,
        null,
      ],
    );
    final t = progress ?? 1;
    return ExcludeSemantics(
      child: SizedBox(
        width: _glass * 2 + 70,
        height: _glass,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(height: 24, width: 120, color: Tones.ink),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                glass((t * 2).clamp(0, 1).toDouble()),
                glass((t * 2 - 1).clamp(0, 1).toDouble()),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
