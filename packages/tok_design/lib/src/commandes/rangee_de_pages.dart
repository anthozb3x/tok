import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../dessins/page_de_photo.dart';
import 'actionnable.dart';
import 'bouton_tok.dart';

/// Des pages à ranger : on les glisse à la souris, ou on les déplace avec les flèches.
class RangeeDePages extends StatelessWidget {
  const RangeeDePages({
    super.key,
    required this.pages,
    required this.onDeplacer,
    required this.onRetirer,
  });

  final List<PageDePhoto> pages;
  final void Function(int de, int vers) onDeplacer;
  final ValueChanged<int> onRetirer;

  /// Au-delà, la rangée défile.
  static const _visibles = 5;
  static const _case = 218.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 340,
    width: (pages.length > _visibles ? _visibles + 0.5 : pages.length) * _case,
    child: ListView.builder(
      scrollDirection: Axis.horizontal,
      itemExtent: _case,
      itemCount: pages.length,
      itemBuilder: (_, rang) => DragTarget<int>(
        onAcceptWithDetails: (d) => onDeplacer(d.data, rang),
        builder: (context, survols, _) => AnimatedPadding(
          duration: const Duration(milliseconds: 120),
          padding: EdgeInsets.only(top: survols.isEmpty ? 8 : 0),
          child: Column(
            children: [
              Draggable<int>(
                data: rang,
                feedback: Opacity(opacity: 0.85, child: pages[rang]),
                childWhenDragging: Opacity(opacity: 0.3, child: pages[rang]),
                child: SurfaceBouton(
                  nom: '${pages[rang].titre}. Les flèches la déplacent.',
                  rayon: 12,
                  action: () {},
                  touches: {
                    LogicalKeyboardKey.arrowLeft: () => onDeplacer(rang, rang - 1),
                    LogicalKeyboardKey.arrowRight: () => onDeplacer(rang, rang + 1),
                  },
                  enfant: pages[rang],
                ),
              ),
              BoutonTok('Retirer', action: () => onRetirer(rang)),
            ],
          ),
        ),
      ),
    ),
  );
}
