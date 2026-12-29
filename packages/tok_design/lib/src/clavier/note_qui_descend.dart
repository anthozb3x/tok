import 'package:flutter/widgets.dart';

import '../base/tons.dart';
import '../base/typo.dart';
import 'geometrie_clavier.dart';

/// Une note au-dessus de sa touche. À jouer, elle est pleine ; à venir, en contour.
class NoteQuiDescend extends StatelessWidget {
  const NoteQuiDescend({
    super.key,
    required this.touche,
    required this.position,
    this.nom = '',
    this.aJouer = false,
    this.hauteur = hauteurMax,
  });

  static const hauteurMax = 74.0;

  final int touche;

  /// La distance entre le bas de la note et le bas du couloir, en pixels.
  final double position;
  final String nom;
  final bool aJouer;
  final double hauteur;

  @override
  Widget build(BuildContext context) => Container(
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: aJouer ? Tons.encre : Tons.papierClair,
      border: Border.all(color: Tons.encre, width: 4),
      borderRadius: BorderRadius.circular(20),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        nom,
        textScaler: TextScaler.noScaling,
        style: Typo.titre(25, aJouer ? Tons.papier : Tons.encre),
      ),
    ),
  );
}

/// La zone où descendent les notes, alignée sur les touches de [plage].
class CouloirDeNotes extends StatelessWidget {
  const CouloirDeNotes({super.key, required this.plage, required this.notes});

  final PlageDeTouches plage;
  final List<NoteQuiDescend> notes;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: LayoutBuilder(
      builder: (context, contraintes) {
        final geometrie = GeometrieClavier.de(plage, contraintes.maxWidth);
        return Stack(
          children: [
            for (final note in notes)
              Positioned(
                left: geometrie.gauche(note.touche) + geometrie.largeurDe(note.touche) * 0.05,
                width: geometrie.largeurDe(note.touche) * 0.9,
                bottom: note.position,
                height: note.hauteur,
                child: note,
              ),
          ],
        );
      },
    ),
  );
}
