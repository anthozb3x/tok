import 'dart:math';
import 'dart:ui';

const _rangs = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6];
const _blanches = [0, 2, 4, 5, 7, 9, 11];
const _noires = {1, 3, 6, 8, 10};

bool estToucheNoire(int midi) => _noires.contains(midi % 12);

/// Le rang d'une touche blanche, ou celui de la blanche à gauche d'une noire.
int rangBlanc(int midi) => midi ~/ 12 * 7 + _rangs[midi % 12];

int toucheBlanche(int rang) => rang ~/ 7 * 12 + _blanches[rang % 7];

/// Les touches montrées : la première, blanche, et le nombre de blanches.
class PlageDeTouches {
  const PlageDeTouches(this.premiere, this.nombre);

  /// 61 touches, du do grave au do aigu.
  static const complete = PlageDeTouches(36, 36);

  /// Le moins de touches blanches qu'un zoom montre.
  static const minimum = 15;

  /// De la touche la plus grave à la plus aiguë, noires comprises.
  factory PlageDeTouches.entre(int grave, int aigue) {
    final fin = rangBlanc(aigue) + (estToucheNoire(aigue) ? 1 : 0);
    return PlageDeTouches(toucheBlanche(rangBlanc(grave)), fin - rangBlanc(grave) + 1);
  }

  /// Un zoom sur [notes], centré, d'au moins [minimum] touches et sans sortir de [dans].
  factory PlageDeTouches.autour(Iterable<int> notes, {PlageDeTouches dans = complete}) {
    if (notes.isEmpty) return dans;
    final serree = PlageDeTouches.entre(notes.reduce(min), notes.reduce(max));
    final nombre = max(minimum, serree.nombre + 2);
    if (nombre >= dans.nombre) return dans;
    final debutDans = rangBlanc(dans.premiere);
    final centre = rangBlanc(serree.premiere) - (nombre - serree.nombre) ~/ 2;
    final debut = centre.clamp(debutDans, debutDans + dans.nombre - nombre);
    return PlageDeTouches(toucheBlanche(debut), nombre);
  }

  final int premiere;
  final int nombre;

  int get derniere => toucheBlanche(rangBlanc(premiere) + nombre - 1);
  bool contient(int midi) => midi >= premiere && midi <= derniere;

  /// Une touche blanche de la plage pour chaque étiquette. Si l'une d'elles sort du
  /// clavier, toutes se répartissent sur les touches disponibles.
  List<int> placer(List<int> touches) {
    if (touches.every(contient)) return touches;
    final debut = rangBlanc(premiere);
    return [
      for (var i = 0; i < touches.length; i++)
        toucheBlanche(debut + ((i + 0.5) * nombre / touches.length).floor()),
    ];
  }

  @override
  bool operator ==(Object other) =>
      other is PlageDeTouches && other.premiere == premiere && other.nombre == nombre;

  @override
  int get hashCode => Object.hash(premiere, nombre);
}

/// Où tombe chaque touche sur une [largeur]. Les nombres à virgule servent au zoom.
class GeometrieClavier {
  const GeometrieClavier(this.debut, this.nombre, this.largeur);

  GeometrieClavier.de(PlageDeTouches plage, double largeur)
    : this(rangBlanc(plage.premiere).toDouble(), plage.nombre.toDouble(), largeur);

  final double debut;
  final double nombre;
  final double largeur;

  double get largeurBlanche => largeur / nombre;
  double get largeurNoire => largeurBlanche * 0.56;

  double gauche(int midi) =>
      (rangBlanc(midi) - debut) * largeurBlanche +
      (estToucheNoire(midi) ? largeurBlanche - largeurNoire / 2 : 0);

  double largeurDe(int midi) => estToucheNoire(midi) ? largeurNoire : largeurBlanche;
  double centre(int midi) => gauche(midi) + largeurDe(midi) / 2;

  /// La touche sous le doigt. Les noires passent devant.
  int toucheSous(Offset point, double hauteurNoire) {
    final blanche = toucheBlanche((debut + point.dx / largeurBlanche).floor());
    if (point.dy > hauteurNoire) return blanche;
    for (final noire in [blanche - 1, blanche + 1]) {
      if (estToucheNoire(noire) && (point.dx - centre(noire)).abs() <= largeurNoire / 2) {
        return noire;
      }
    }
    return blanche;
  }
}
