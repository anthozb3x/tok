import 'package:flutter/widgets.dart';

import '../base/svg_path.dart';
import '../base/inking.dart';
import '../base/shapes.g.dart';
import 'painted_shape.dart';

class TokLogo extends StatelessWidget {
  const TokLogo({super.key, this.size = 100});

  final double size;

  static final _word = readSvgPath(wordPath, filling: PathFillType.evenOdd);

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'tok',
    image: true,
    child: CustomPaint(
      size: Size(size, size * wordBox.height / wordBox.width),
      painter: PaintedShape(path: _word, box: Offset.zero & wordBox, tone: Inking.stroke(context)),
    ),
  );
}
