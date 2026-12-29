import 'package:flutter/widgets.dart';

/// Une forme de la marque, agrandie de [boite] à la taille du widget.
class FormePeinte extends CustomPainter {
  const FormePeinte({required this.chemin, required this.boite, required this.ton, this.fond});

  final Path chemin;
  final Rect boite;
  final Color ton;
  final Color? fond;

  @override
  void paint(Canvas toile, Size taille) {
    if (fond != null) toile.drawRect(Offset.zero & taille, Paint()..color = fond!);
    toile.scale(taille.width / boite.width);
    toile.translate(-boite.left, -boite.top);
    toile.drawPath(chemin, Paint()..color = ton);
  }

  @override
  bool shouldRepaint(FormePeinte ancien) =>
      ancien.chemin != chemin || ancien.ton != ton || ancien.fond != fond;
}
