import 'package:flutter/widgets.dart';

import '../base/tones.dart';
import '../base/typo.dart';
import 'keyboard_geometry.dart';

/// Une note au-dessus de sa touche. À jouer, elle est pleine ; à venir, en contour.
class FallingNote extends StatelessWidget {
  const FallingNote({
    super.key,
    required this.pianoKey,
    required this.position,
    this.name = '',
    this.toPlay = false,
    this.height = maxHeight,
  });

  static const maxHeight = 74.0;

  final int pianoKey;

  /// La distance entre le bas de la note et le bas du couloir, en pixels.
  final double position;
  final String name;
  final bool toPlay;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: toPlay ? Tones.ink : Tones.lightPaper,
      border: Border.all(color: Tones.ink, width: 4),
      borderRadius: BorderRadius.circular(20),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        name,
        textScaler: TextScaler.noScaling,
        style: Typo.title(25, toPlay ? Tones.paper : Tones.ink),
      ),
    ),
  );
}

/// La zone où descendent les notes, alignée sur les touches de [plage].
class NotesLane extends StatelessWidget {
  const NotesLane({super.key, required this.span, required this.notes});

  final KeySpan span;
  final List<FallingNote> notes;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final geometry = KeyboardGeometry.de(span, constraints.maxWidth);
        return Stack(
          children: [
            for (final note in notes)
              Positioned(
                left: geometry.left(note.pianoKey) + geometry.widthOf(note.pianoKey) * 0.05,
                width: geometry.widthOf(note.pianoKey) * 0.9,
                bottom: note.position,
                height: note.height,
                child: note,
              ),
          ],
        );
      },
    ),
  );
}
