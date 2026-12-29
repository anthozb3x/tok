import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart';

import 'piece_state.dart';

/// The sheet of a passage, as a page for the book or as a ribbon for playing. The drawing is
/// only read again when it changes.
class PassageSheet extends StatefulWidget {
  const PassageSheet({
    super.key,
    required this.loaded,
    this.ribbon = false,
    this.game,
    this.missed = const {},
    this.highlightedMeasure,
  });

  final LoadedPiece loaded;
  final bool ribbon;
  final Playing? game;
  final Set<NoteId> missed;

  /// The number of a measure to highlight.
  final int? highlightedMeasure;

  @override
  State<PassageSheet> createState() => _PassageSheetState();
}

class _PassageSheetState extends State<PassageSheet> {
  String? _source;
  Drawing? _drawing;

  String? get _svg {
    final drawings = widget.loaded.desk.open.drawings;
    return (widget.ribbon ? drawings.ribbons : drawings.pages).elementAtOrNull(
      widget.loaded.number - 1,
    );
  }

  void _reread() {
    final svg = _svg;
    if (identical(svg, _source)) return;
    _source = svg;
    _drawing = svg == null ? null : readVerovioDrawing(svg);
  }

  @override
  Widget build(BuildContext context) {
    _reread();
    final drawing = _drawing;
    if (drawing == null) return const _NoDrawing();
    final passage = widget.loaded.passage;
    final game = widget.game;
    final highlighted = widget.highlightedMeasure;
    return DrawnSheet(
      drawing: drawing,
      description: tr('Sheet music of passage {0}, measures {1} to {2}', [
        passage.number,
        passage.first,
        passage.last,
      ]),
      ribbon: widget.ribbon,
      ties: {
        for (final n in widget.loaded.piece.notesOf(passage))
          for (final l in n.tied) l.value: n.id.value,
      },
      states: {
        for (final id in game?.played ?? const <NoteId>{}) id.value: NoteState.played,
        for (final id in {...?game?.missed, ...widget.missed}) id.value: NoteState.missed,
      },
      steps: [for (final n in game?.current ?? const <Note>[]) n.id.value],
      highlightedMeasure: highlighted == null ? null : highlighted - passage.first,
    );
  }
}

/// A MIDI file only has notes.
class _NoDrawing extends StatelessWidget {
  const _NoDrawing();

  @override
  Widget build(BuildContext context) => Center(
    child: TokText(
      tr('This piece comes from a MIDI file.\nIt has no sheet music, but you can play it.'),
      role: TextRole.note,
      alignment: TextAlign.center,
    ),
  );
}

/// The ribbon in its card, at the top of the playing screens.
class RibbonCard extends StatelessWidget {
  const RibbonCard({
    super.key,
    required this.loaded,
    this.game,
    this.missed = const {},
    this.highlightedMeasure,
  });

  static const height = 156.0;

  final LoadedPiece loaded;
  final Playing? game;
  final Set<NoteId> missed;
  final int? highlightedMeasure;

  @override
  Widget build(BuildContext context) => TokCard(
    width: Dimensions.sheet,
    margins: TokCard.sheet,
    content: SizedBox(
      height: height,
      child: PassageSheet(
        loaded: loaded,
        ribbon: true,
        game: game,
        missed: missed,
        highlightedMeasure: highlightedMeasure,
      ),
    ),
  );
}
