import 'dart:math';
import 'dart:ui';

const _ranks = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6];
const _whites = [0, 2, 4, 5, 7, 9, 11];
const _blackKeys = {1, 3, 6, 8, 10};

bool isBlackKey(int midi) => _blackKeys.contains(midi % 12);

/// Le rang d'une touche blanche, ou celui de la blanche à gauche d'une noire.
int whiteRank(int midi) => midi ~/ 12 * 7 + _ranks[midi % 12];

int whiteKey(int rank) => rank ~/ 7 * 12 + _whites[rank % 7];

/// Les touches montrées : la première, blanche, et le nombre de blanches.
class KeySpan {
  const KeySpan(this.first, this.number);

  /// 61 touches, du do grave au do aigu.
  static const complete = KeySpan(36, 36);

  /// Le moins de touches blanches qu'un zoom montre.
  static const minimum = 15;

  /// De la touche la plus grave à la plus aiguë, noires comprises.
  factory KeySpan.between(int low, int high) {
    final end = whiteRank(high) + (isBlackKey(high) ? 1 : 0);
    return KeySpan(whiteKey(whiteRank(low)), end - whiteRank(low) + 1);
  }

  /// Un zoom sur [notes], centré, d'au moins [minimum] touches et sans sortir de [dans].
  factory KeySpan.around(Iterable<int> notes, {KeySpan within = complete}) {
    if (notes.isEmpty) return within;
    final tight = KeySpan.between(notes.reduce(min), notes.reduce(max));
    final number = max(minimum, tight.number + 2);
    if (number >= within.number) return within;
    final startsIn = whiteRank(within.first);
    final center = whiteRank(tight.first) - (number - tight.number) ~/ 2;
    final start = center.clamp(startsIn, startsIn + within.number - number);
    return KeySpan(whiteKey(start), number);
  }

  final int first;
  final int number;

  int get last => whiteKey(whiteRank(first) + number - 1);
  bool contains(int midi) => midi >= first && midi <= last;

  /// Une touche blanche de la plage pour chaque étiquette. Si l'une d'elles sort du
  /// clavier, toutes se répartissent sur les touches disponibles.
  List<int> place(List<int> keys) {
    if (keys.every(contains)) return keys;
    final start = whiteRank(first);
    return [
      for (var i = 0; i < keys.length; i++)
        whiteKey(start + ((i + 0.5) * number / keys.length).floor()),
    ];
  }

  @override
  bool operator ==(Object other) =>
      other is KeySpan && other.first == first && other.number == number;

  @override
  int get hashCode => Object.hash(first, number);
}

/// Où tombe chaque touche sur une [largeur]. Les nombres à virgule servent au zoom.
class KeyboardGeometry {
  const KeyboardGeometry(this.start, this.number, this.width);

  KeyboardGeometry.de(KeySpan span, double width)
    : this(whiteRank(span.first).toDouble(), span.number.toDouble(), width);

  final double start;
  final double number;
  final double width;

  double get whiteWidth => width / number;
  double get blackWidth => whiteWidth * 0.56;

  double left(int midi) =>
      (whiteRank(midi) - start) * whiteWidth + (isBlackKey(midi) ? whiteWidth - blackWidth / 2 : 0);

  double widthOf(int midi) => isBlackKey(midi) ? blackWidth : whiteWidth;
  double center(int midi) => left(midi) + widthOf(midi) / 2;

  /// La touche sous le doigt. Les noires passent devant.
  int keyUnder(Offset point, double blackHeight) {
    final white = whiteKey((start + point.dx / whiteWidth).floor());
    if (point.dy > blackHeight) return white;
    for (final black in [white - 1, white + 1]) {
      if (isBlackKey(black) && (point.dx - center(black)).abs() <= blackWidth / 2) {
        return black;
      }
    }
    return white;
  }
}
