import 'package:flutter/widgets.dart';

import '../base/tons.dart';
import '../base/typo.dart';

/// Un réglage : son titre, une aide et le contrôle à droite.
class LigneDeReglage extends StatelessWidget {
  const LigneDeReglage({super.key, required this.titre, this.aide, this.controle});

  final String titre;
  final String? aide;
  final Widget? controle;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 82),
    child: Row(
      spacing: 32,
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titre, style: Typo.intitule()),
              if (aide != null) Text(aide!, style: Typo.note()),
            ],
          ),
        ),
        ?controle,
      ],
    ),
  );
}

/// Des réglages l'un sous l'autre, séparés par un trait de papier.
class PileDeReglages extends StatelessWidget {
  const PileDeReglages({super.key, required this.lignes});

  final List<Widget> lignes;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (i, ligne) in lignes.indexed) ...[
        if (i > 0)
          const SizedBox(
            height: 2,
            width: double.infinity,
            child: ColoredBox(color: Tons.papier),
          ),
        ligne,
      ],
    ],
  );
}
