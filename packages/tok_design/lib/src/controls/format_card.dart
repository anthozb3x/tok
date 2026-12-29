import 'package:flutter/widgets.dart';

import '../base/tones.dart';
import '../base/typo.dart';
import '../screen/tok_card.dart';
import 'actionable.dart';

enum FileFormat { sheet, midi, photo }

/// Une façon d'ajouter un morceau : un dessin, un titre et une explication.
class FormatCard extends StatelessWidget {
  const FormatCard({
    super.key,
    required this.format,
    required this.title,
    required this.hint,
    required this.action,
  });

  final FileFormat format;
  final String title;
  final String hint;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => ButtonSurface(
    name: '$title. $hint',
    action: action,
    radius: 22,
    child: TokCard(
      width: 330,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CustomPaint(size: const Size.square(96), painter: _Format(format)),
          const SizedBox(height: 40),
          Text(title, style: Typo.title(32)),
          Text(hint, style: Typo.note()),
        ],
      ),
    ),
  );
}

class _Format extends CustomPainter {
  const _Format(this.format);

  final FileFormat format;

  static final _ink = Paint()..color = Tones.ink;
  static final _light = Paint()..color = Tones.lightPaper;

  @override
  void paint(Canvas canvas, Size size) => switch (format) {
    FileFormat.sheet => _sheet(canvas),
    FileFormat.midi => _midi(canvas),
    FileFormat.photo => _photo(canvas),
  };

  void _sheet(Canvas canvas) {
    for (final y in [30.0, 44.0, 58.0, 72.0]) {
      canvas.drawRect(Rect.fromLTRB(8, y - 2, 88, y + 2), _ink);
    }
    canvas.save();
    canvas.translate(38, 66);
    canvas.rotate(-0.384);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 28, height: 20), _ink);
    canvas.restore();
    canvas.drawRRect(RRect.fromLTRBR(47, 11, 53, 65, const Radius.circular(3)), _ink);
  }

  void _midi(Canvas canvas) {
    canvas.drawCircle(const Offset(48, 48), 40, _ink);
    for (final (x, y) in [(22.0, 50.0), (29.0, 31.0), (48.0, 23.0), (67.0, 31.0), (74.0, 50.0)]) {
      canvas.drawCircle(Offset(x, y), 5.4, _light);
    }
  }

  void _photo(Canvas canvas) {
    canvas.drawRRect(RRect.fromLTRBR(6, 24, 90, 84, const Radius.circular(16)), _ink);
    canvas.drawRRect(RRect.fromLTRBR(32, 12, 64, 34, const Radius.circular(8)), _ink);
    canvas.drawCircle(const Offset(48, 54), 18, _light);
    canvas.drawCircle(const Offset(48, 54), 9, _ink);
  }

  @override
  bool shouldRepaint(_Format old) => old.format != format;
}
