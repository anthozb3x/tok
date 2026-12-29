import 'dart:math';

import 'package:flutter/widgets.dart';

/// What a stroke stands for, to know which tone to paint it with.
enum Role { staff, head, ink }

/// An element of the drawing, already placed: a shape, or a text.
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

  /// The `id` of the note it belongs to.
  final String? note;
  final bool full;
  final double thickness;
  final StrokeCap tip;
  final StrokeJoin join;
  final TextPainter? text;
  final Offset origin;
}

/// A sheet ready to paint, at its original size.
class Drawing {
  Drawing({
    required this.size,
    required this.traces,
    required this.notes,
    required this.measures,
    this.unknown = const {},
    List<(Offset, Drawing)>? parts,
  }) : _parts = parts;

  /// Several ribbons end to end, their staves on the same line. Adding one at the end moves
  /// none of the others sideways.
  factory Drawing.row(List<Drawing> ribbons) {
    double staves(Drawing d) => d.measures.isEmpty ? 0 : d.measures.first.top;
    final above = ribbons.map(staves).fold(0.0, max);
    final below = ribbons.map((d) => d.size.height - staves(d)).fold(0.0, max);
    final parts = <(Offset, Drawing)>[];
    var width = 0.0;
    for (final d in ribbons) {
      parts.add((Offset(width, above - staves(d)), d));
      width += d.size.width;
    }
    return Drawing(
      size: Size(width, above + below),
      traces: const [],
      notes: {
        for (final (offset, d) in parts)
          for (final MapEntry(:key, :value) in d.notes.entries) key: value.shift(offset),
      },
      measures: [
        for (final (offset, d) in parts)
          for (final m in d.measures) m.shift(offset),
      ],
      parts: parts,
    );
  }

  final List<(Offset, Drawing)>? _parts;

  /// What to paint, and where. A drawing on its own is its only part.
  List<(Offset, Drawing)> get parts => _parts ?? [(Offset.zero, this)];

  final Size size;
  final List<Trace> traces;

  /// The place of every note, by `id`.
  final Map<String, Rect> notes;

  /// The place of every measure, in order.
  final List<Rect> measures;

  /// The elements the reader cannot draw.
  final Set<String> unknown;

  /// The strip to highlight to play these notes together, as tall as their staves.
  Rect? strip(Iterable<String> ids) {
    final places = [for (final id in ids) ?notes[id]];
    if (places.isEmpty) return null;
    final zone = places.reduce((a, b) => a.expandToInclude(b));
    final measure = measures.where((m) => m.inflate(1).contains(places.first.center)).firstOrNull;
    // A note outside the staff may leave its measure.
    final staves = measure ?? _nearest(places.first.center) ?? zone;
    return Rect.fromLTRB(
      zone.left,
      zone.top < staves.top ? zone.top : staves.top,
      zone.right,
      zone.bottom > staves.bottom ? zone.bottom : staves.bottom,
    ).inflate(margin);
  }

  /// The measure and what sticks out of its staves, without spilling over its neighbors.
  Rect? measureFrame(int rank) {
    final measure = measures.elementAtOrNull(rank);
    if (measure == null) return null;
    final inside = notes.values.where(
      (n) => measure.overlaps(Rect.fromLTRB(n.left, -1e9, n.right, 1e9)),
    );
    // A page has several lines: notes of another line do not count.
    final near = inside.where((n) => (n.center.dy - measure.center.dy).abs() < measure.height);
    final zone = near.fold(measure, (z, n) => z.expandToInclude(n));
    return Rect.fromLTRB(measure.left - 2, zone.top - 30, measure.right + 2, zone.bottom + 14);
  }

  /// The air around a highlight.
  static const margin = 9.0;

  Rect? _nearest(Offset point) {
    double gap(Rect r) => (r.center - point).distance;
    return measures.isEmpty ? null : measures.reduce((a, b) => gap(a) <= gap(b) ? a : b);
  }
}
