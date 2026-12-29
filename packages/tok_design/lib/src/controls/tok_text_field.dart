import 'package:flutter/widgets.dart';

import '../base/tones.dart';
import '../base/typo.dart';
import 'actionable.dart';

/// Un champ d'une ligne, avec son libellé au-dessus.
class TokTextField extends StatefulWidget {
  const TokTextField({
    super.key,
    required this.caption,
    required this.value,
    this.onChange,
    this.size = 24,
  });

  final String caption;
  final String value;
  final ValueChanged<String>? onChange;
  final double size;

  @override
  State<TokTextField> createState() => _TokTextFieldState();
}

class _TokTextFieldState extends State<TokTextField>
    implements TextSelectionGestureDetectorBuilderDelegate {
  late final _text = TextEditingController(text: widget.value);
  late final _focus = FocusNode()..addListener(() => setState(() {}));
  late final _gestures = TextSelectionGestureDetectorBuilder(delegate: this);

  @override
  final editableTextKey = GlobalKey<EditableTextState>();
  @override
  bool get forcePressEnabled => false;
  @override
  bool get selectionEnabled => true;

  @override
  void didUpdateWidget(TokTextField old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value && widget.value != _text.text) _text.text = widget.value;
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      ExcludeSemantics(child: Text(widget.caption, style: Typo.loud(Tones.softText))),
      Semantics(
        label: widget.caption,
        textField: true,
        child: FocusContour(
          visible: _focus.hasFocus,
          radius: 14,
          child: Container(
            width: 520,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Tones.lightPaper,
              borderRadius: BorderRadius.circular(14),
            ),
            child: _gestures.buildGestureDetector(
              behavior: HitTestBehavior.translucent,
              child: EditableText(
                key: editableTextKey,
                controller: _text,
                focusNode: _focus,
                style: Typo.title(widget.size).copyWith(height: 1.2),
                cursorColor: Tones.ink,
                backgroundCursorColor: Tones.darkPaper,
                selectionColor: Tones.darkPaper,
                rendererIgnoresPointer: true,
                onChanged: widget.onChange,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
