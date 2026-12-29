import 'dart:ui';

final _token = RegExp(r'[A-Za-z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?');
const _arguments = {'M': 2, 'L': 2, 'H': 1, 'V': 1, 'C': 6, 'S': 4, 'Q': 4, 'T': 2, 'A': 7, 'Z': 0};

/// Lit l'attribut `d` d'un chemin SVG. Toutes les commandes sont gérées, sauf les
/// drapeaux d'arc collés (`a1 1 0 01…`), que ni Verovio ni nos formes ne produisent.
Path readSvgPath(String d, {PathFillType filling = PathFillType.nonZero}) {
  final reader = _Reader(Path()..fillType = filling);
  final tokens = _token.allMatches(d).map((m) => m[0]!).toList();
  var i = 0;
  var command = '';
  while (i < tokens.length) {
    if (_arguments.containsKey(tokens[i].toUpperCase())) {
      command = tokens[i++];
    } else if (command.isEmpty || command.toUpperCase() == 'Z') {
      throw FormatException('Chemin SVG illisible', d, i);
    }
    final number = _arguments[command.toUpperCase()]!;
    if (i + number > tokens.length) throw FormatException('Chemin SVG incomplet', d, i);
    final values = [
      for (final j in tokens.sublist(i, i + number))
        double.tryParse(j) ?? (throw FormatException('Nombre attendu', d, i)),
    ];
    i += number;
    reader.execute(command, values);
    // Après un déplacement, les paires suivantes sont des lignes.
    if (command == 'M') command = 'L';
    if (command == 'm') command = 'l';
  }
  return reader.path;
}

class _Reader {
  _Reader(this.path);

  final Path path;
  Offset _here = Offset.zero;
  Offset _initial = Offset.zero;
  Offset? _cubicReview;
  Offset? _quadraticReview;

  void execute(String command, List<double> v) {
    final base = command == command.toLowerCase() ? _here : Offset.zero;
    Offset point(int i) => base + Offset(v[i], v[i + 1]);
    final cubic = _cubicReview;
    final quadratic = _quadraticReview;
    _cubicReview = _quadraticReview = null;
    switch (command.toUpperCase()) {
      case 'M':
        _here = _initial = point(0);
        path.moveTo(_here.dx, _here.dy);
      case 'L':
        _line(point(0));
      case 'H':
        _line(Offset(base.dx + v[0], _here.dy));
      case 'V':
        _line(Offset(_here.dx, base.dy + v[0]));
      case 'C':
        _cubic(point(0), point(2), point(4));
      case 'S':
        _cubic(_glint(cubic), point(0), point(2));
      case 'Q':
        _quadratic(point(0), point(2));
      case 'T':
        _quadratic(_glint(quadratic), point(0));
      case 'A':
        _here = point(5);
        path.arcToPoint(
          _here,
          radius: Radius.elliptical(v[0].abs(), v[1].abs()),
          rotation: v[2],
          largeArc: v[3] != 0,
          clockwise: v[4] != 0,
        );
      case 'Z':
        path.close();
        _here = _initial;
    }
  }

  Offset _glint(Offset? review) => review == null ? _here : _here * 2 - review;

  void _line(Offset end) {
    _here = end;
    path.lineTo(end.dx, end.dy);
  }

  void _cubic(Offset a, Offset b, Offset end) {
    path.cubicTo(a.dx, a.dy, b.dx, b.dy, end.dx, end.dy);
    _cubicReview = b;
    _here = end;
  }

  void _quadratic(Offset a, Offset end) {
    path.quadraticBezierTo(a.dx, a.dy, end.dx, end.dy);
    _quadraticReview = a;
    _here = end;
  }
}
