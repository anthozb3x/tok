import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../base/chemin_svg.dart';
import '../base/formes.g.dart';
import '../base/tons.dart';
import '../clavier/geometrie_clavier.dart';
import '../commandes/actionnable.dart';
import 'figures.dart';

/// Une note de l'éditeur. Sans [midi], c'est un silence. Les temps sont en noires.
typedef NoteAModifier = ({int? midi, double debut, double duree, String nom});

/// Une mesure simplifiée où l'on choisit une note. Le vrai dessin revient quand on valide.
class MesureAModifier extends StatelessWidget {
  const MesureAModifier({
    super.key,
    required this.notes,
    required this.choisie,
    required this.temps,
    required this.grave,
    required this.onChoix,
  });

  final List<NoteAModifier> notes;
  final int choisie;

  /// La durée prévue par le chiffrage.
  final double temps;

  /// En clé de fa, pour la main gauche.
  final bool grave;
  final ValueChanged<int> onChoix;

  static const _taille = Size(560, 190);
  static const _marge = 84.0;

  double _x(NoteAModifier n) {
    final fin = notes.fold(temps, (m, n) => n.debut + n.duree > m ? n.debut + n.duree : m);
    return _marge + n.debut / fin * (_taille.width - _marge - 10) + 16;
  }

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: _taille,
    child: Stack(
      children: [
        CustomPaint(size: _taille, painter: _Portee(grave)),
        for (final (i, n) in notes.indexed)
          Positioned(
            left: _x(n) - 20,
            width: 44,
            top: 0,
            bottom: 0,
            child: SurfaceBouton(
              nom: '${n.nom}, ${nomDeFigure(n.duree)}',
              choisie: i == choisie,
              rayon: 17,
              action: () => onChoix(i),
              touches: {
                LogicalKeyboardKey.arrowRight: () => onChoix(choisie + 1),
                LogicalKeyboardKey.arrowLeft: () => onChoix(choisie - 1),
              },
              enfant: CustomPaint(
                painter: _Note(n, choisie: i == choisie, grave: grave),
              ),
            ),
          ),
      ],
    ),
  );
}

const _haut = 71.0;
const _pas = 6.0;
const _bas = _haut + 8 * _pas;

/// Le bas de la portée est un mi en clé de sol, un sol en clé de fa.
double _hauteurDe(int midi, {required bool grave}) =>
    _bas - (rangBlanc(midi) - rangBlanc(grave ? 43 : 64)) * _pas;

class _Portee extends CustomPainter {
  const _Portee(this.grave);

  final bool grave;
  static final _cle = lireCheminSvg(cheminCle);

  @override
  void paint(Canvas toile, Size taille) {
    final trait = Paint()
      ..color = Tons.portee
      ..strokeWidth = 1.2;
    for (var y = _haut; y <= _bas; y += 2 * _pas) {
      toile.drawLine(Offset(0, y), Offset(taille.width, y), trait);
    }
    toile
      ..drawLine(const Offset(0.6, _haut), const Offset(0.6, _bas), trait)
      ..drawLine(Offset(taille.width - 0.6, _haut), Offset(taille.width - 0.6, _bas), trait);
    if (grave) {
      peindreSymbole(toile, SymboleMusical.cleDeFa, const Offset(12, _haut + 2 * _pas), 48);
      return;
    }
    toile
      ..save()
      ..translate(8, _haut - 15)
      ..scale(0.82)
      ..drawPath(_cle, Paint()..color = Tons.encre)
      ..restore();
  }

  @override
  bool shouldRepaint(_Portee ancien) => ancien.grave != grave;
}

class _Note extends CustomPainter {
  const _Note(this.note, {required this.choisie, required this.grave});

  final NoteAModifier note;
  final bool choisie;
  final bool grave;

  @override
  void paint(Canvas toile, Size taille) {
    if (choisie) {
      toile.drawRRect(
        RRect.fromRectAndRadius((Offset.zero & taille).deflate(4), const Radius.circular(17)),
        Paint()..color = Tons.papierSombre,
      );
    }
    final midi = note.midi;
    if (midi == null) {
      peindreSilence(toile, note.duree, const Offset(20, _haut + 4 * _pas));
      return;
    }
    // Loin de la portée, une note reste au bord : on la reconnaît à son nom et à sa touche.
    final y = _hauteurDe(midi, grave: grave).clamp(14.0, taille.height - 14);
    final supplement = Paint()
      ..color = Tons.encre
      ..strokeWidth = 1.6;
    for (var l = _bas + 2 * _pas; l <= y + 0.1; l += 2 * _pas) {
      toile.drawLine(Offset(8, l), Offset(32, l), supplement);
    }
    for (var l = _haut - 2 * _pas; l >= y - 0.1; l -= 2 * _pas) {
      toile.drawLine(Offset(8, l), Offset(32, l), supplement);
    }
    if (estToucheNoire(midi)) {
      peindreSymbole(toile, SymboleMusical.diese, Offset(0, y), 40);
    }
    peindreFigure(toile, note.duree, Offset(20, y), Tons.encre, versLeBas: y < _haut + 4 * _pas);
  }

  @override
  bool shouldRepaint(_Note ancien) =>
      ancien.note != note || ancien.choisie != choisie || ancien.grave != grave;
}
