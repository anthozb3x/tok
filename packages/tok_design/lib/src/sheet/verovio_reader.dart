import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:xml/xml.dart';

import '../base/svg_path.dart';
import '../base/tones.dart';
import 'drawing.dart';

const _noteGroups = {'note', 'chord'};
const _noDrawing = {'title', 'desc', 'defs', 'style', 'metadata'};

/// Convertit un SVG de Verovio en [Dessin]. À faire une seule fois par passage.
/// Un élément inconnu est signalé : le reste se dessine quand même.
Drawing readVerovioDrawing(String svg) {
  final drawing = _VerovioReader(XmlDocument.parse(svg).rootElement).read();
  if (drawing.unknown.isNotEmpty) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: UnsupportedError('Éléments SVG inconnus : ${drawing.unknown.join(', ')}'),
        library: 'tok_design',
      ),
    );
  }
  return drawing;
}

/// Ce qu'un élément hérite de ses parents.
class _Context {
  const _Context(this.placement, {this.note, this.head = false, this.staff = false});

  final Matrix4 placement;
  final String? note;
  final bool head;
  final bool staff;

  _Context using({Matrix4? placement, String? note, bool? head, bool? staff}) => _Context(
    placement ?? this.placement,
    note: note ?? this.note,
    head: head ?? this.head,
    staff: staff ?? this.staff,
  );
}

class _VerovioReader {
  _VerovioReader(this._root);

  final XmlElement _root;
  final _traces = <Trace>[];
  final _notes = <String, Rect>{};
  final _measures = <Rect>[];
  final _unknown = <String>{};
  late final _symbols = {
    for (final defs in _root.findElements('defs'))
      for (final e in defs.childElements) '#${e.getAttribute('id')}': e,
  };

  Drawing read() {
    final size = Size(_root._number('width'), _root._number('height'));
    _children(_root, _Context(Matrix4.identity()));
    return Drawing(
      size: size,
      traces: _traces,
      notes: _notes,
      measures: _measures,
      unknown: _unknown,
    );
  }

  void _children(XmlElement e, _Context c) {
    for (final child in e.childElements) {
      _element(child, c);
    }
  }

  void _element(XmlElement e, _Context parent) {
    final name = e.localName;
    if (_noDrawing.contains(name)) return;
    final c = parent.using(placement: parent.placement.multiplied(_transformation(e)));
    switch (name) {
      case 'svg':
        _children(e, c.using(placement: c.placement.multiplied(_framing(e))));
      case 'g':
        _group(e, c);
      case 'use':
        final symbol = _symbols[e.getAttribute('href', namespaceUri: '*')];
        if (symbol == null) {
          _unknown.add('use sans symbole');
        } else {
          final offset = Matrix4.translationValues(e._number('x'), e._number('y'), 0);
          _element(symbol, c.using(placement: c.placement.multiplied(offset)));
        }
      case 'text':
        _text(e, c);
      default:
        final path = _shape(e);
        if (path == null) {
          _unknown.add(name);
        } else {
          _trace(e, path, c);
        }
    }
  }

  void _group(XmlElement e, _Context c) {
    final classes = (e.getAttribute('class') ?? '').split(' ').toSet();
    final id = e.getAttribute('id');
    if (classes.contains('placeholder')) return;
    // Une liaison porte la note d'où elle part.
    final initial = e.getAttribute('data-startid')?.replaceFirst('#', '');
    final note = classes.contains('chord')
        ? e
              .findAllElements('g')
              .where((g) => g.getAttribute('class') == 'note')
              .firstOrNull
              ?.getAttribute('id')
        : classes.any(_noteGroups.contains)
        ? id
        : initial;
    final start = _traces.length;
    _children(
      e,
      c.using(
        note: note,
        head: classes.contains('notehead') ? true : null,
        // Les lignes sont posées à même la portée. La clé et les notes ont leur groupe.
        staff: classes.contains('staff'),
      ),
    );
    final added = _traces.skip(start);
    if (classes.contains('note') && id != null) {
      final heads = added.where((t) => t.role == Role.head);
      final place = _union(heads.isEmpty ? added : heads);
      if (place != null) _notes[id] = place;
    }
    if (classes.contains('measure')) {
      final place = _union(added.where((t) => t.role == Role.staff));
      if (place != null) _measures.add(place);
    }
  }

  /// Un dessin garde ses proportions : la hauteur donne l'échelle des traits.
  double _scale(Matrix4 m) => sqrt(m.entry(0, 1) * m.entry(0, 1) + m.entry(1, 1) * m.entry(1, 1));

  Rect? _union(Iterable<Trace> traces) {
    final zones = [for (final t in traces) ?t.path?.getBounds()];
    return zones.isEmpty ? null : zones.reduce((a, b) => a.expandToInclude(b));
  }

  /// L'agrandissement d'un `viewBox` vers la taille de l'image.
  Matrix4 _framing(XmlElement e) {
    final box = e.getAttribute('viewBox')?.split(RegExp('[ ,]+')).map(double.parse).toList();
    if (box == null) return Matrix4.identity();
    final scale = _root._number('width') / box[2];
    return Matrix4.diagonal3Values(scale, scale, 1)
      ..multiply(Matrix4.translationValues(-box[0], -box[1], 0));
  }

  static final _operation = RegExp(r'(\w+)\(([^)]*)\)');

  Matrix4 _transformation(XmlElement e) {
    final total = Matrix4.identity();
    for (final m in _operation.allMatches(e.getAttribute('transform') ?? '')) {
      final v = m[2]!.trim().split(RegExp('[ ,]+')).map(double.parse).toList();
      switch (m[1]) {
        case 'translate':
          total.multiply(Matrix4.translationValues(v[0], v.length > 1 ? v[1] : 0, 0));
        case 'scale':
          total.multiply(Matrix4.diagonal3Values(v[0], v.length > 1 ? v[1] : v[0], 1));
        case 'rotate':
          final (x, y) = v.length > 2 ? (v[1], v[2]) : (0.0, 0.0);
          total
            ..multiply(Matrix4.translationValues(x, y, 0))
            ..rotateZ(v[0] * 0.017453292519943295)
            ..multiply(Matrix4.translationValues(-x, -y, 0));
        default:
          _unknown.add('${m[1]}()');
      }
    }
    return total;
  }

  Path? _shape(XmlElement e) {
    switch (e.localName) {
      case 'path':
        return readSvgPath(e.getAttribute('d') ?? '');
      case 'polygon' || 'polyline':
        final n = (e.getAttribute('points') ?? '').trim().split(RegExp(r'[\s,]+'));
        final points = [
          for (var i = 0; i + 1 < n.length; i += 2)
            Offset(double.parse(n[i]), double.parse(n[i + 1])),
        ];
        return Path()..addPolygon(points, e.localName == 'polygon');
      case 'rect':
        final zone = Rect.fromLTWH(
          e._number('x'),
          e._number('y'),
          e._number('width'),
          e._number('height'),
        );
        return Path()..addRRect(RRect.fromRectAndRadius(zone, Radius.circular(e._number('rx'))));
      case 'ellipse':
        return Path()..addOval(
          Rect.fromCenter(
            center: Offset(e._number('cx'), e._number('cy')),
            width: e._number('rx') * 2,
            height: e._number('ry') * 2,
          ),
        );
      default:
        return null;
    }
  }

  void _trace(XmlElement e, Path path, _Context c) {
    final thickness = e.getAttribute('stroke') == 'none' ? 0.0 : e._number('stroke-width');
    _traces.add(
      Trace.shape(
        path.transform(c.placement.storage)..fillType = PathFillType.nonZero,
        role: c.head
            ? Role.head
            : c.staff
            ? Role.staff
            : Role.ink,
        note: c.note,
        full: e.getAttribute('fill') != 'none' && e.localName != 'polyline',
        thickness: thickness * _scale(c.placement),
        tip: e.getAttribute('stroke-linecap') == 'round' ? StrokeCap.round : StrokeCap.butt,
        join: e.getAttribute('stroke-linejoin') == 'round' ? StrokeJoin.round : StrokeJoin.miter,
      ),
    );
  }

  /// Un tempo ou un numéro de mesure. Les notes y sont écrites avec la police Leipzig.
  void _text(XmlElement e, _Context c) {
    final scale = _scale(c.placement);
    final pieces = <TextSpan>[];
    void read(XmlElement parent, String? font, double size) {
      final family = parent.getAttribute('font-family') ?? font;
      final body = parent.getAttribute('font-size') == null ? size : parent._number('font-size');
      for (final n in parent.children) {
        if (n is XmlElement) read(n, family, body);
        if (n is! XmlText || n.value.trim().isEmpty) continue;
        final music = family == 'Leipzig';
        pieces.add(
          TextSpan(
            text: n.value.replaceAll('\n', ''),
            style: TextStyle(
              fontFamily: 'packages/tok_design/${music ? 'Leipzig' : 'Onest'}',
              fontSize: body * scale,
              color: Tones.ink,
            ),
          ),
        );
      }
    }

    read(e, null, 0);
    if (pieces.isEmpty) return;
    final text = TextPainter(
      text: TextSpan(children: pieces),
      textDirection: TextDirection.ltr,
    )..layout();
    final anchor = switch (e.getAttribute('text-anchor')) {
      'middle' => text.width / 2,
      'end' => text.width,
      _ => 0.0,
    };
    final point = MatrixUtils.transformPoint(c.placement, Offset(e._number('x'), e._number('y')));
    final base = text.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    _traces.add(Trace.text(text, point - Offset(anchor, base)));
  }
}

extension on XmlElement {
  double _number(String attribute) =>
      double.tryParse((getAttribute(attribute) ?? '').replaceFirst('px', '')) ?? 0;
}
