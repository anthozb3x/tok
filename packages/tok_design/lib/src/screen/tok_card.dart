import 'package:flutter/widgets.dart';

import '../base/inking.dart';
import '../base/dimensions.dart';
import '../base/tones.dart';

/// A sheet of light paper, with rounded corners.
class TokCard extends StatelessWidget {
  const TokCard({super.key, required this.content, this.margins = wide, this.width});

  static const wide = EdgeInsets.symmetric(vertical: 26, horizontal: 30);
  static const narrow = EdgeInsets.symmetric(vertical: 6, horizontal: 32);
  static const sheet = EdgeInsets.fromLTRB(34, 16, 34, 12);

  final Widget content;
  final EdgeInsets margins;
  final double? width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    padding: margins,
    decoration: BoxDecoration(
      color: Tones.lightPaper,
      borderRadius: BorderRadius.circular(Dimensions.cardRadius),
    ),
    child: Inking(inverse: false, child: content),
  );
}
