import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../base/encrage.dart';
import '../base/hachures.dart';
import '../base/mesures.dart';
import '../base/tons.dart';
import 'dessin.dart';

enum EtatNote { aVenir, aJouer, jouee, ratee, douteuse }

/// Peint une partition de Verovio. Changer [etats] ou [pas] ne relit pas le dessin.
///
/// Elle remplit la place donnée. Un ruban trop long pour sa hauteur glisse et suit [pas].
class PartitionDessinee extends StatelessWidget {
  const PartitionDessinee({
    super.key,
    required this.dessin,
    required this.description,
    this.etats = const {},
    this.liaisons = const {},
    this.pas = const [],
    this.mesureSurlignee,
    this.mesureSeule,
    this.ruban = false,
  });

  final Dessin dessin;

  /// Lue par les lecteurs d'écran.
  final String description;
  final Map<String, EtatNote> etats;

  /// Pour chaque note absorbée par une liaison, la note qui commence : elles partagent un état.
  final Map<String, String> liaisons;

  /// Les notes à jouer maintenant, sous la surbrillance.
  final List<String> pas;

  /// Le rang d'une mesure à surligner, à partir de 0.
  final int? mesureSurlignee;

  /// Le rang d'une mesure à montrer seule, agrandie.
  final int? mesureSeule;
  final bool ruban;

  Rect? get _cible {
    final mesure = mesureSurlignee;
    if (mesure != null && mesure < dessin.mesures.length) {
      return dessin.mesures[mesure].inflate(Dessin.marge);
    }
    return dessin.bande(pas);
  }

  @override
  Widget build(BuildContext context) {
    final cible = _cible;
    return Semantics(
      image: true,
      label: description,
      child: cible == null
          ? _peindre(null)
          : TweenAnimationBuilder<Rect?>(
              tween: RectTween(end: cible),
              duration: dureeSelon(context, Mouvements.surbrillance),
              curve: Mouvements.courbeSurbrillance,
              builder: (_, bande, _) => _peindre(bande),
            ),
    );
  }

  Widget _peindre(Rect? bande) => CustomPaint(
    size: Size.infinite,
    painter: PeintreDePartition(
      dessin: dessin,
      etats: etats,
      liaisons: liaisons,
      bande: bande,
      ruban: ruban,
      cadre: mesureSeule == null ? null : dessin.cadreDeLaMesure(mesureSeule!),
    ),
  );
}

class PeintreDePartition extends CustomPainter {
  const PeintreDePartition({
    required this.dessin,
    this.etats = const {},
    this.liaisons = const {},
    this.bande,
    this.ruban = false,
    this.cadre,
  });

  final Dessin dessin;
  final Map<String, EtatNote> etats;
  final Map<String, String> liaisons;
  final Rect? bande;
  final bool ruban;

  /// La partie du dessin à montrer. Par défaut, tout.
  final Rect? cadre;

  @override
  void paint(Canvas toile, Size taille) {
    final (echelle, origine) = _cadrer(taille);
    toile.save();
    if (ruban) toile.clipRect(Offset.zero & taille);
    toile.translate(origine.dx, origine.dy);
    toile.scale(echelle);
    // Une mesure seule cache ses voisines.
    if (cadre != null) toile.clipRect(cadre!);
    if (bande != null) {
      toile.drawRRect(
        RRect.fromRectAndRadius(bande!, const Radius.circular(17)),
        Paint()..color = Tons.papierSombre,
      );
    }
    for (final t in dessin.traces) {
      _peindre(toile, t);
    }
    for (final MapEntry(key: id, value: etat) in etats.entries) {
      final place = dessin.notes[id];
      if (etat == EtatNote.douteuse && place != null) _entourer(toile, place);
    }
    toile.restore();
  }

  (double, Offset) _cadrer(Size taille) {
    final zone = cadre;
    if (zone != null) {
      final echelle = min(taille.width / zone.width, taille.height / zone.height);
      final centre = taille.center(Offset.zero);
      return (echelle, centre - zone.center * echelle);
    }
    final parHauteur = taille.height / dessin.taille.height;
    if (ruban && dessin.taille.width * parHauteur > taille.width) {
      final long = dessin.taille.width * parHauteur;
      final suivi = taille.width / 2 - (bande?.center.dx ?? 0) * parHauteur;
      return (parHauteur, Offset(suivi.clamp(taille.width - long, 0), 0));
    }
    final echelle = min(parHauteur, taille.width / dessin.taille.width);
    final reste = Offset(
      taille.width - dessin.taille.width * echelle,
      taille.height - dessin.taille.height * echelle,
    );
    return (echelle, reste / 2);
  }

  EtatNote? _etat(Trace t) => t.note == null ? null : etats[liaisons[t.note] ?? t.note];

  void _peindre(Canvas toile, Trace t) {
    if (t.texte != null) return t.texte!.paint(toile, t.origine);
    final etat = _etat(t);
    final chemin = t.chemin!;
    if (etat == EtatNote.ratee && t.role == Role.tete) return _rayer(toile, chemin);
    final ton = t.role == Role.portee
        ? Tons.portee
        : etat == EtatNote.jouee
        ? Tons.dejaJoue
        : Tons.encre;
    final pinceau = Paint()..color = ton;
    if (t.plein) toile.drawPath(chemin, pinceau);
    if (t.epaisseur > 0) {
      pinceau
        ..style = PaintingStyle.stroke
        ..strokeWidth = t.epaisseur
        ..strokeCap = t.bout
        ..strokeJoin = t.jointure;
      toile.drawPath(chemin, pinceau);
    }
  }

  /// Une tête ratée grossit un peu et se remplit de hachures.
  void _rayer(Canvas toile, Path tete) {
    final centre = tete.getBounds().center;
    toile.save();
    toile.translate(centre.dx, centre.dy);
    toile.rotate(-0.38);
    final zone = Rect.fromCenter(center: Offset.zero, width: 25, height: 17);
    peindreHachures(toile, Path()..addOval(zone), epaisseur: 3, pas: 7);
    toile.drawOval(
      zone,
      Paint()
        ..color = Tons.encre
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    toile.restore();
  }

  void _entourer(Canvas toile, Rect place) => toile.drawRRect(
    RRect.fromRectAndRadius(place.inflate(8), const Radius.circular(10)),
    Paint()
      ..color = Tons.encre
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3,
  );

  @override
  bool shouldRepaint(PeintreDePartition ancien) =>
      ancien.dessin != dessin ||
      ancien.bande != bande ||
      ancien.ruban != ruban ||
      ancien.cadre != cadre ||
      !mapEquals(ancien.etats, etats);
}
