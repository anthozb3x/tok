import 'dart:async';

import 'package:flutter/widgets.dart';

import '../base/chemin_svg.dart';
import '../base/encrage.dart';
import '../base/formes.g.dart';
import '../base/mesures.dart';
import 'forme_peinte.dart';

enum Pose { attend, marche, pas, court, saut, dodo, rate }

/// Le personnage. En [Pose.marche], il change de pied à chaque temps.
class PianoQuiMarche extends StatefulWidget {
  const PianoQuiMarche({
    super.key,
    this.pose = Pose.attend,
    this.tempo = 70,
    this.taille = Mesures.piano,
  });

  final Pose pose;

  /// En temps par minute.
  final double tempo;
  final double taille;

  @override
  State<PianoQuiMarche> createState() => _PianoQuiMarcheState();
}

class _PianoQuiMarcheState extends State<PianoQuiMarche> {
  Timer? _temps;
  bool _autrePied = false;

  bool get _immobile => dureeSelon(context, Mouvements.page) == Duration.zero;

  void _regler() {
    _temps?.cancel();
    _temps = null;
    _autrePied = false;
    if (widget.pose != Pose.marche || _immobile) return;
    _temps = Timer.periodic(
      Duration(microseconds: (60e6 / widget.tempo).round()),
      (_) => setState(() => _autrePied = !_autrePied),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _regler();
  }

  @override
  void didUpdateWidget(PianoQuiMarche ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.pose != widget.pose || ancien.tempo != widget.tempo) _regler();
  }

  @override
  void dispose() {
    _temps?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pose = _immobile
        ? Pose.attend
        : _autrePied
        ? Pose.pas
        : widget.pose;
    return PoseDessinee(pose: pose, taille: widget.taille);
  }
}

/// Une seule pose, immobile.
class PoseDessinee extends StatelessWidget {
  const PoseDessinee({super.key, required this.pose, required this.taille});

  final Pose pose;
  final double taille;

  static final _chemins = <Pose, Path>{};

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(taille, taille * 304 / 400),
      painter: FormePeinte(
        chemin: _chemins[pose] ??= lireCheminSvg(
          cheminsPoses[pose.name]!,
          remplissage: PathFillType.evenOdd,
        ),
        boite: const Rect.fromLTWH(-80, -34, 400, 304),
        ton: Encrage.trait(context),
      ),
    ),
  );
}
