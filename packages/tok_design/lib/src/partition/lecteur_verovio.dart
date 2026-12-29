import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:xml/xml.dart';

import '../base/chemin_svg.dart';
import '../base/tons.dart';
import 'dessin.dart';

const _groupesDeNotes = {'note', 'chord'};
const _sansDessin = {'title', 'desc', 'defs', 'style', 'metadata'};

/// Convertit un SVG de Verovio en [Dessin]. À faire une seule fois par passage.
/// Un élément inconnu est signalé : le reste se dessine quand même.
Dessin lireDessinVerovio(String svg) {
  final dessin = _LecteurVerovio(XmlDocument.parse(svg).rootElement).lire();
  if (dessin.inconnus.isNotEmpty) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: UnsupportedError('Éléments SVG inconnus : ${dessin.inconnus.join(', ')}'),
        library: 'tok_design',
      ),
    );
  }
  return dessin;
}

/// Ce qu'un élément hérite de ses parents.
class _Contexte {
  const _Contexte(this.placement, {this.note, this.tete = false, this.portee = false});

  final Matrix4 placement;
  final String? note;
  final bool tete;
  final bool portee;

  _Contexte avec({Matrix4? placement, String? note, bool? tete, bool? portee}) => _Contexte(
    placement ?? this.placement,
    note: note ?? this.note,
    tete: tete ?? this.tete,
    portee: portee ?? this.portee,
  );
}

class _LecteurVerovio {
  _LecteurVerovio(this._racine);

  final XmlElement _racine;
  final _traces = <Trace>[];
  final _notes = <String, Rect>{};
  final _mesures = <Rect>[];
  final _inconnus = <String>{};
  late final _symboles = {
    for (final defs in _racine.findElements('defs'))
      for (final e in defs.childElements) '#${e.getAttribute('id')}': e,
  };

  Dessin lire() {
    final taille = Size(_racine._nombre('width'), _racine._nombre('height'));
    _enfants(_racine, _Contexte(Matrix4.identity()));
    return Dessin(
      taille: taille,
      traces: _traces,
      notes: _notes,
      mesures: _mesures,
      inconnus: _inconnus,
    );
  }

  void _enfants(XmlElement e, _Contexte c) {
    for (final enfant in e.childElements) {
      _element(enfant, c);
    }
  }

  void _element(XmlElement e, _Contexte parent) {
    final nom = e.localName;
    if (_sansDessin.contains(nom)) return;
    final c = parent.avec(placement: parent.placement.multiplied(_transformation(e)));
    switch (nom) {
      case 'svg':
        _enfants(e, c.avec(placement: c.placement.multiplied(_cadrage(e))));
      case 'g':
        _groupe(e, c);
      case 'use':
        final symbole = _symboles[e.getAttribute('href', namespaceUri: '*')];
        if (symbole == null) {
          _inconnus.add('use sans symbole');
        } else {
          final decalage = Matrix4.translationValues(e._nombre('x'), e._nombre('y'), 0);
          _element(symbole, c.avec(placement: c.placement.multiplied(decalage)));
        }
      case 'text':
        _texte(e, c);
      default:
        final chemin = _forme(e);
        if (chemin == null) {
          _inconnus.add(nom);
        } else {
          _tracer(e, chemin, c);
        }
    }
  }

  void _groupe(XmlElement e, _Contexte c) {
    final classes = (e.getAttribute('class') ?? '').split(' ').toSet();
    final id = e.getAttribute('id');
    if (classes.contains('placeholder')) return;
    // Une liaison porte la note d'où elle part.
    final depart = e.getAttribute('data-startid')?.replaceFirst('#', '');
    final note = classes.contains('chord')
        ? e
              .findAllElements('g')
              .where((g) => g.getAttribute('class') == 'note')
              .firstOrNull
              ?.getAttribute('id')
        : classes.any(_groupesDeNotes.contains)
        ? id
        : depart;
    final debut = _traces.length;
    _enfants(
      e,
      c.avec(
        note: note,
        tete: classes.contains('notehead') ? true : null,
        // Les lignes sont posées à même la portée. La clé et les notes ont leur groupe.
        portee: classes.contains('staff'),
      ),
    );
    final nouvelles = _traces.skip(debut);
    if (classes.contains('note') && id != null) {
      final tetes = nouvelles.where((t) => t.role == Role.tete);
      final place = _union(tetes.isEmpty ? nouvelles : tetes);
      if (place != null) _notes[id] = place;
    }
    if (classes.contains('measure')) {
      final place = _union(nouvelles.where((t) => t.role == Role.portee));
      if (place != null) _mesures.add(place);
    }
  }

  /// Un dessin garde ses proportions : la hauteur donne l'échelle des traits.
  double _echelle(Matrix4 m) => sqrt(m.entry(0, 1) * m.entry(0, 1) + m.entry(1, 1) * m.entry(1, 1));

  Rect? _union(Iterable<Trace> traces) {
    final zones = [for (final t in traces) ?t.chemin?.getBounds()];
    return zones.isEmpty ? null : zones.reduce((a, b) => a.expandToInclude(b));
  }

  /// L'agrandissement d'un `viewBox` vers la taille de l'image.
  Matrix4 _cadrage(XmlElement e) {
    final boite = e.getAttribute('viewBox')?.split(RegExp('[ ,]+')).map(double.parse).toList();
    if (boite == null) return Matrix4.identity();
    final echelle = _racine._nombre('width') / boite[2];
    return Matrix4.diagonal3Values(echelle, echelle, 1)
      ..multiply(Matrix4.translationValues(-boite[0], -boite[1], 0));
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
          _inconnus.add('${m[1]}()');
      }
    }
    return total;
  }

  Path? _forme(XmlElement e) {
    switch (e.localName) {
      case 'path':
        return lireCheminSvg(e.getAttribute('d') ?? '');
      case 'polygon' || 'polyline':
        final n = (e.getAttribute('points') ?? '').trim().split(RegExp(r'[\s,]+'));
        final points = [
          for (var i = 0; i + 1 < n.length; i += 2)
            Offset(double.parse(n[i]), double.parse(n[i + 1])),
        ];
        return Path()..addPolygon(points, e.localName == 'polygon');
      case 'rect':
        final zone = Rect.fromLTWH(
          e._nombre('x'),
          e._nombre('y'),
          e._nombre('width'),
          e._nombre('height'),
        );
        return Path()..addRRect(RRect.fromRectAndRadius(zone, Radius.circular(e._nombre('rx'))));
      case 'ellipse':
        return Path()..addOval(
          Rect.fromCenter(
            center: Offset(e._nombre('cx'), e._nombre('cy')),
            width: e._nombre('rx') * 2,
            height: e._nombre('ry') * 2,
          ),
        );
      default:
        return null;
    }
  }

  void _tracer(XmlElement e, Path chemin, _Contexte c) {
    final epaisseur = e.getAttribute('stroke') == 'none' ? 0.0 : e._nombre('stroke-width');
    _traces.add(
      Trace.forme(
        chemin.transform(c.placement.storage)..fillType = PathFillType.nonZero,
        role: c.tete
            ? Role.tete
            : c.portee
            ? Role.portee
            : Role.encre,
        note: c.note,
        plein: e.getAttribute('fill') != 'none' && e.localName != 'polyline',
        epaisseur: epaisseur * _echelle(c.placement),
        bout: e.getAttribute('stroke-linecap') == 'round' ? StrokeCap.round : StrokeCap.butt,
        jointure: e.getAttribute('stroke-linejoin') == 'round'
            ? StrokeJoin.round
            : StrokeJoin.miter,
      ),
    );
  }

  /// Un tempo ou un numéro de mesure. Les notes y sont écrites avec la police Leipzig.
  void _texte(XmlElement e, _Contexte c) {
    final echelle = _echelle(c.placement);
    final morceaux = <TextSpan>[];
    void lire(XmlElement parent, String? police, double taille) {
      final famille = parent.getAttribute('font-family') ?? police;
      final corps = parent.getAttribute('font-size') == null ? taille : parent._nombre('font-size');
      for (final n in parent.children) {
        if (n is XmlElement) lire(n, famille, corps);
        if (n is! XmlText || n.value.trim().isEmpty) continue;
        final musique = famille == 'Leipzig';
        morceaux.add(
          TextSpan(
            text: n.value.replaceAll('\n', ''),
            style: TextStyle(
              fontFamily: 'packages/tok_design/${musique ? 'Leipzig' : 'Onest'}',
              fontSize: corps * echelle,
              color: Tons.encre,
            ),
          ),
        );
      }
    }

    lire(e, null, 0);
    if (morceaux.isEmpty) return;
    final texte = TextPainter(
      text: TextSpan(children: morceaux),
      textDirection: TextDirection.ltr,
    )..layout();
    final ancre = switch (e.getAttribute('text-anchor')) {
      'middle' => texte.width / 2,
      'end' => texte.width,
      _ => 0.0,
    };
    final point = MatrixUtils.transformPoint(c.placement, Offset(e._nombre('x'), e._nombre('y')));
    final base = texte.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    _traces.add(Trace.texte(texte, point - Offset(ancre, base)));
  }
}

extension on XmlElement {
  double _nombre(String attribut) =>
      double.tryParse((getAttribute(attribut) ?? '').replaceFirst('px', '')) ?? 0;
}
