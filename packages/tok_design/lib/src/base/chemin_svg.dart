import 'dart:ui';

final _jeton = RegExp(r'[A-Za-z]|[-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?');
const _arguments = {'M': 2, 'L': 2, 'H': 1, 'V': 1, 'C': 6, 'S': 4, 'Q': 4, 'T': 2, 'A': 7, 'Z': 0};

/// Lit l'attribut `d` d'un chemin SVG. Toutes les commandes sont gérées, sauf les
/// drapeaux d'arc collés (`a1 1 0 01…`), que ni Verovio ni nos formes ne produisent.
Path lireCheminSvg(String d, {PathFillType remplissage = PathFillType.nonZero}) {
  final lecteur = _Lecteur(Path()..fillType = remplissage);
  final jetons = _jeton.allMatches(d).map((m) => m[0]!).toList();
  var i = 0;
  var commande = '';
  while (i < jetons.length) {
    if (_arguments.containsKey(jetons[i].toUpperCase())) {
      commande = jetons[i++];
    } else if (commande.isEmpty || commande.toUpperCase() == 'Z') {
      throw FormatException('Chemin SVG illisible', d, i);
    }
    final nombre = _arguments[commande.toUpperCase()]!;
    if (i + nombre > jetons.length) throw FormatException('Chemin SVG incomplet', d, i);
    final valeurs = [
      for (final j in jetons.sublist(i, i + nombre))
        double.tryParse(j) ?? (throw FormatException('Nombre attendu', d, i)),
    ];
    i += nombre;
    lecteur.executer(commande, valeurs);
    // Après un déplacement, les paires suivantes sont des lignes.
    if (commande == 'M') commande = 'L';
    if (commande == 'm') commande = 'l';
  }
  return lecteur.chemin;
}

class _Lecteur {
  _Lecteur(this.chemin);

  final Path chemin;
  Offset _ici = Offset.zero;
  Offset _depart = Offset.zero;
  Offset? _controleCubique;
  Offset? _controleQuadratique;

  void executer(String commande, List<double> v) {
    final base = commande == commande.toLowerCase() ? _ici : Offset.zero;
    Offset point(int i) => base + Offset(v[i], v[i + 1]);
    final cubique = _controleCubique;
    final quadratique = _controleQuadratique;
    _controleCubique = _controleQuadratique = null;
    switch (commande.toUpperCase()) {
      case 'M':
        _ici = _depart = point(0);
        chemin.moveTo(_ici.dx, _ici.dy);
      case 'L':
        _ligne(point(0));
      case 'H':
        _ligne(Offset(base.dx + v[0], _ici.dy));
      case 'V':
        _ligne(Offset(_ici.dx, base.dy + v[0]));
      case 'C':
        _cubique(point(0), point(2), point(4));
      case 'S':
        _cubique(_reflet(cubique), point(0), point(2));
      case 'Q':
        _quadratique(point(0), point(2));
      case 'T':
        _quadratique(_reflet(quadratique), point(0));
      case 'A':
        _ici = point(5);
        chemin.arcToPoint(
          _ici,
          radius: Radius.elliptical(v[0].abs(), v[1].abs()),
          rotation: v[2],
          largeArc: v[3] != 0,
          clockwise: v[4] != 0,
        );
      case 'Z':
        chemin.close();
        _ici = _depart;
    }
  }

  Offset _reflet(Offset? controle) => controle == null ? _ici : _ici * 2 - controle;

  void _ligne(Offset fin) {
    _ici = fin;
    chemin.lineTo(fin.dx, fin.dy);
  }

  void _cubique(Offset a, Offset b, Offset fin) {
    chemin.cubicTo(a.dx, a.dy, b.dx, b.dy, fin.dx, fin.dy);
    _controleCubique = b;
    _ici = fin;
  }

  void _quadratique(Offset a, Offset fin) {
    chemin.quadraticBezierTo(a.dx, a.dy, fin.dx, fin.dy);
    _controleQuadratique = a;
    _ici = fin;
  }
}
