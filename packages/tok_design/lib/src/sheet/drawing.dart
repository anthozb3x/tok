import 'package:flutter/widgets.dart';

/// Ce qu'un trait représente, pour savoir de quel ton le peindre.
enum Role { staff, head, ink }

/// Un élément du dessin, déjà placé : une forme, ou un texte.
class Trace {
  const Trace.shape(
    this.path, {
    this.role = Role.ink,
    this.note,
    this.full = true,
    this.thickness = 0,
    this.tip = StrokeCap.butt,
    this.join = StrokeJoin.miter,
  }) : text = null,
       origin = Offset.zero;

  const Trace.text(this.text, this.origin)
    : path = null,
      role = Role.ink,
      note = null,
      full = true,
      thickness = 0,
      tip = StrokeCap.butt,
      join = StrokeJoin.miter;

  final Path? path;
  final Role role;

  /// L'`id` de la note à laquelle il appartient.
  final String? note;
  final bool full;
  final double thickness;
  final StrokeCap tip;
  final StrokeJoin join;
  final TextPainter? text;
  final Offset origin;
}

/// Une partition prête à peindre, à sa taille d'origine.
class Drawing {
  Drawing({
    required this.size,
    required this.traces,
    required this.notes,
    required this.measures,
    this.unknown = const {},
  });

  final Size size;
  final List<Trace> traces;

  /// La place de chaque note, par `id`.
  final Map<String, Rect> notes;

  /// La place de chaque mesure, dans l'ordre.
  final List<Rect> measures;

  /// Les éléments que le lecteur ne sait pas dessiner.
  final Set<String> unknown;

  /// La bande à surligner pour jouer ces notes ensemble, sur la hauteur de leurs portées.
  Rect? strip(Iterable<String> ids) {
    final places = [for (final id in ids) ?notes[id]];
    if (places.isEmpty) return null;
    final zone = places.reduce((a, b) => a.expandToInclude(b));
    final measure = measures.where((m) => m.inflate(1).contains(places.first.center)).firstOrNull;
    // Une note hors de la portée peut sortir de sa mesure.
    final staves = measure ?? _nearest(places.first.center) ?? zone;
    return Rect.fromLTRB(
      zone.left,
      zone.top < staves.top ? zone.top : staves.top,
      zone.right,
      zone.bottom > staves.bottom ? zone.bottom : staves.bottom,
    ).inflate(margin);
  }

  /// La mesure et ce qui dépasse de ses portées, sans déborder sur ses voisines.
  Rect? measureFrame(int rank) {
    final measure = measures.elementAtOrNull(rank);
    if (measure == null) return null;
    final inside = notes.values.where(
      (n) => measure.overlaps(Rect.fromLTRB(n.left, -1e9, n.right, 1e9)),
    );
    // Une page a plusieurs lignes : les notes d'une autre ligne ne comptent pas.
    final near = inside.where((n) => (n.center.dy - measure.center.dy).abs() < measure.height);
    final zone = near.fold(measure, (z, n) => z.expandToInclude(n));
    return Rect.fromLTRB(measure.left - 2, zone.top - 30, measure.right + 2, zone.bottom + 14);
  }

  /// L'air autour d'une surbrillance.
  static const margin = 9.0;

  Rect? _nearest(Offset point) {
    double gap(Rect r) => (r.center - point).distance;
    return measures.isEmpty ? null : measures.reduce((a, b) => gap(a) <= gap(b) ? a : b);
  }
}
