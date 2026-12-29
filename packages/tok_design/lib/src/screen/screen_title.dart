import 'package:flutter/widgets.dart';

import '../base/inking.dart';
import '../base/typo.dart';
import '../base/tones.dart';

/// The big title of a screen, with a sentence below and sometimes a note above.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(
    this.title, {
    super.key,
    this.phrase,
    this.note,
    this.above,
    this.size = Typo.screenTitleSize,
    this.alignment = TextAlign.center,
  });

  final String title;

  /// A sentence of body text.
  final String? phrase;

  /// A short bold caption, close to the title.
  final String? note;
  final String? above;
  final double size;
  final TextAlign alignment;

  @override
  Widget build(BuildContext context) {
    final stroke = Inking.stroke(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment == TextAlign.center
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        if (above != null) ...[Text(above!, style: Typo.loud(stroke)), const SizedBox(height: 8)],
        Semantics(
          header: true,
          child: Text(title, textAlign: alignment, style: Typo.title(size, stroke)),
        ),
        if (note != null) ...[const SizedBox(height: 2), Text(note!, style: Typo.loud(stroke))],
        if (phrase != null) ...[
          const SizedBox(height: 16),
          Text(phrase!, textAlign: alignment, style: Typo.body(stroke)),
        ],
      ],
    );
  }
}

enum TextRole { title, figure, body, note, loud }

/// Body text, in one of the styles of the brand.
class TokText extends StatelessWidget {
  const TokText(
    this.text, {
    super.key,
    this.role = TextRole.body,
    this.size,
    this.alignment = TextAlign.start,
    this.lines,
  });

  final String text;
  final TextRole role;

  /// Only for a title.
  final double? size;
  final TextAlign alignment;
  final int? lines;

  @override
  Widget build(BuildContext context) {
    final stroke = Inking.stroke(context);
    final soft = Inking.isInverted(context) ? stroke : Tones.softText;
    return Text(
      text,
      textAlign: alignment,
      maxLines: lines,
      overflow: lines == null ? null : TextOverflow.ellipsis,
      style: switch (role) {
        TextRole.title => Typo.title(size ?? Typo.titleSize, stroke),
        TextRole.figure => Typo.title(size ?? Typo.figureSize, stroke),
        TextRole.body => Typo.body(stroke),
        TextRole.note => Typo.note(soft),
        TextRole.loud => Typo.loud(stroke),
      },
    );
  }
}
