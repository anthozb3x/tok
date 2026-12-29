import 'package:meta/meta.dart';

import '../partition/morceau.dart';
import '../partition/valeurs.dart';
import 'relecture.dart';

/// Une note de la mesure qu'on corrige. Sans [hauteur], c'est un silence.
@immutable
class NoteDuBrouillon {
  const NoteDuBrouillon(this.id, this.hauteur, this.debut, this.duree);
  final IdNote id;
  final Hauteur? hauteur;

  /// Depuis le début de la mesure.
  final Beat debut;
  final Beat duree;
}

/// Une mesure, pour une main, pendant qu'on la corrige. Rien n'est écrit avant de valider :
/// chaque geste donne un nouveau brouillon, et [precedent] permet d'annuler.
@immutable
class Brouillon {
  const Brouillon._(this.mesure, this.main, this.notes, this.choisie, this.gestes, this.precedent);

  factory Brouillon.de(Morceau morceau, {required int mesure, required Main main, IdNote? note}) {
    final debut = morceau.mesures[mesure - 1].debut;
    final notes = [
      for (final n in morceau.notes)
        if (n.mesure == mesure && n.main == main && !n.petite)
          NoteDuBrouillon(n.id, n.hauteur, n.debut - debut, n.duree),
    ];
    final rang = notes.indexWhere((n) => n.id == note);
    return Brouillon._(mesure, main, notes, rang < 0 ? 0 : rang, const [], null);
  }

  /// Les figures que l'éditeur propose, en noires. Pointées, elles durent la moitié de plus.
  static const figures = [Beat.quatre, Beat.deux, Beat.un, Beat.demi];

  final int mesure;
  final Main main;
  final List<NoteDuBrouillon> notes;
  final int choisie;

  /// Ce que l'atelier devra faire.
  final List<Correction> gestes;
  final Brouillon? precedent;

  NoteDuBrouillon? get note => notes.elementAtOrNull(choisie);
  bool get change => gestes.isNotEmpty;

  /// La durée remplie, pour dire s'il manque ou s'il reste du temps.
  Beat get remplie =>
      notes.fold(Beat.zero, (fin, n) => n.debut + n.duree > fin ? n.debut + n.duree : fin);

  Brouillon choisir(int rang) => rang < 0 || rang >= notes.length
      ? this
      : Brouillon._(mesure, main, notes, rang, gestes, precedent);

  Brouillon _faire(List<NoteDuBrouillon> notes, int choisie, Correction geste) => Brouillon._(
    mesure,
    main,
    List.unmodifiable(notes),
    notes.isEmpty ? 0 : choisie.clamp(0, notes.length - 1),
    [...gestes, geste],
    this,
  );

  Brouillon changerHauteur(Hauteur hauteur) {
    final n = note;
    if (n == null || n.hauteur == hauteur) return this;
    return _faire(
      [...notes]..[choisie] = NoteDuBrouillon(n.id, hauteur, n.debut, n.duree),
      choisie,
      ChangerNote(n.id, hauteur: hauteur),
    );
  }

  /// Les notes d'un accord changent ensemble, et la suite se décale.
  Brouillon changerDuree(Beat duree) {
    final n = note;
    if (n == null || n.duree.egale(duree)) return this;
    final ecart = duree.valeur - n.duree.valeur;
    return _faire(
      [
        for (final m in notes)
          if (m.debut.egale(n.debut) && m.duree.egale(n.duree))
            NoteDuBrouillon(m.id, m.hauteur, m.debut, duree)
          else
            _decaler(m, apres: n.debut + n.duree, ecart: ecart),
      ],
      choisie,
      ChangerNote(n.id, duree: duree),
    );
  }

  Brouillon mettreUnSilence() {
    final n = note;
    if (n == null || n.hauteur == null) return this;
    if (_enAccord(n)) return supprimer();
    return _faire(
      [...notes]..[choisie] = NoteDuBrouillon(n.id, null, n.debut, n.duree),
      choisie,
      MettreUnSilence(n.id),
    );
  }

  Brouillon supprimer() {
    final n = note;
    if (n == null) return this;
    final ecart = _enAccord(n) ? 0.0 : -n.duree.valeur;
    return _faire(
      [
        for (final m in notes)
          if (m.id != n.id) _decaler(m, apres: n.debut + n.duree, ecart: ecart),
      ],
      choisie - 1,
      SupprimerNote(n.id),
    );
  }

  /// Une copie de la note choisie, juste après elle.
  Brouillon ajouter() {
    final n = note;
    if (n == null) return this;
    final id = IdNote('c$mesure-${gestes.length + 1}-${n.id.valeur}');
    final fin = n.debut + n.duree;
    final hauteur = n.hauteur ?? Hauteur.doCentral;
    final suite = [
      for (final m in notes) _decaler(m, apres: fin, ecart: n.duree.valeur),
      NoteDuBrouillon(id, hauteur, fin, n.duree),
    ]..sort((a, b) => a.debut.valeur.compareTo(b.debut.valeur));
    return _faire(
      suite,
      suite.indexWhere((m) => m.id == id),
      AjouterNote(id, apres: n.id, hauteur: hauteur, duree: n.duree),
    );
  }

  bool _enAccord(NoteDuBrouillon n) =>
      notes.any((m) => m.id != n.id && m.debut.egale(n.debut) && m.duree.egale(n.duree));

  static NoteDuBrouillon _decaler(
    NoteDuBrouillon n, {
    required Beat apres,
    required double ecart,
  }) => n.debut < apres && !n.debut.egale(apres)
      ? n
      : NoteDuBrouillon(
          n.id,
          n.hauteur,
          Beat((n.debut.valeur + ecart).clamp(0, double.infinity)),
          n.duree,
        );
}
