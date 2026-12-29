import 'package:flutter/widgets.dart';

/// Ce qu'un trait représente, pour savoir de quel ton le peindre.
enum Role { portee, tete, encre }

/// Un élément du dessin, déjà placé : une forme, ou un texte.
class Trace {
  const Trace.forme(
    this.chemin, {
    this.role = Role.encre,
    this.note,
    this.plein = true,
    this.epaisseur = 0,
    this.bout = StrokeCap.butt,
    this.jointure = StrokeJoin.miter,
  }) : texte = null,
       origine = Offset.zero;

  const Trace.texte(this.texte, this.origine)
    : chemin = null,
      role = Role.encre,
      note = null,
      plein = true,
      epaisseur = 0,
      bout = StrokeCap.butt,
      jointure = StrokeJoin.miter;

  final Path? chemin;
  final Role role;

  /// L'`id` de la note à laquelle il appartient.
  final String? note;
  final bool plein;
  final double epaisseur;
  final StrokeCap bout;
  final StrokeJoin jointure;
  final TextPainter? texte;
  final Offset origine;
}

/// Une partition prête à peindre, à sa taille d'origine.
class Dessin {
  Dessin({
    required this.taille,
    required this.traces,
    required this.notes,
    required this.mesures,
    this.inconnus = const {},
  });

  final Size taille;
  final List<Trace> traces;

  /// La place de chaque note, par `id`.
  final Map<String, Rect> notes;

  /// La place de chaque mesure, dans l'ordre.
  final List<Rect> mesures;

  /// Les éléments que le lecteur ne sait pas dessiner.
  final Set<String> inconnus;

  /// La bande à surligner pour jouer ces notes ensemble, sur la hauteur de leurs portées.
  Rect? bande(Iterable<String> ids) {
    final places = [for (final id in ids) ?notes[id]];
    if (places.isEmpty) return null;
    final zone = places.reduce((a, b) => a.expandToInclude(b));
    final mesure = mesures.where((m) => m.inflate(1).contains(places.first.center)).firstOrNull;
    // Une note hors de la portée peut sortir de sa mesure.
    final portees = mesure ?? _plusProche(places.first.center) ?? zone;
    return Rect.fromLTRB(
      zone.left,
      zone.top < portees.top ? zone.top : portees.top,
      zone.right,
      zone.bottom > portees.bottom ? zone.bottom : portees.bottom,
    ).inflate(marge);
  }

  /// La mesure et ce qui dépasse de ses portées, sans déborder sur ses voisines.
  Rect? cadreDeLaMesure(int rang) {
    final mesure = mesures.elementAtOrNull(rang);
    if (mesure == null) return null;
    final dedans = notes.values.where(
      (n) => mesure.overlaps(Rect.fromLTRB(n.left, -1e9, n.right, 1e9)),
    );
    // Une page a plusieurs lignes : les notes d'une autre ligne ne comptent pas.
    final proches = dedans.where((n) => (n.center.dy - mesure.center.dy).abs() < mesure.height);
    final zone = proches.fold(mesure, (z, n) => z.expandToInclude(n));
    return Rect.fromLTRB(mesure.left - 2, zone.top - 30, mesure.right + 2, zone.bottom + 14);
  }

  /// L'air autour d'une surbrillance.
  static const marge = 9.0;

  Rect? _plusProche(Offset point) {
    double ecart(Rect r) => (r.center - point).distance;
    return mesures.isEmpty ? null : mesures.reduce((a, b) => ecart(a) <= ecart(b) ? a : b);
  }
}
