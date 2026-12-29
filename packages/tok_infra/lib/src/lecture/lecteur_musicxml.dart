import 'dart:math';

import 'package:tok_domaine/tok_domaine.dart';
import 'package:xml/xml.dart';

const _demiTons = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11};
const _enNoires = {'whole': 4.0, 'half': 2.0, 'quarter': 1.0, 'eighth': 0.5, '16th': 0.25};

/// Lit un MusicXML par parties (`score-partwise`).
PartitionLue lireMusicXml(String texte, String titreParDefaut) {
  final racine = XmlDocument.parse(texte).rootElement;
  if (racine.localName != 'score-partwise') throw FormatException('racine ${racine.localName}');
  final parties = racine.findElements('part').toList();
  final ids = _Identifiants(racine);
  final lectures = [for (final (rang, partie) in parties.indexed) _Partie(rang, ids)..lire(partie)];
  final compositeur = racine
      .findAllElements('creator')
      .where((e) => e.getAttribute('type') == 'composer')
      .firstOrNull;
  return PartitionLue(
    titre: _titre(racine) ?? titreParDefaut,
    compositeur: compositeur?.innerText.trim() ?? '',
    tempo: _tempo(racine) ?? Tempo.parDefautPartition,
    mesures: _mesures(lectures),
    notes: [for (final l in lectures) ...l.notes],
    pedales: [for (final l in lectures) ...l.pedales],
  );
}

String? _titre(XmlElement racine) {
  final titre = racine.getElement('work')?._texte('work-title');
  if (titre != null && titre.isNotEmpty) return titre;
  final mouvement = racine._texte('movement-title');
  return mouvement == null || mouvement.isEmpty ? null : mouvement;
}

Tempo? _tempo(XmlElement racine) {
  for (final e in racine.descendantElements) {
    if (e.localName == 'sound') {
      final tempo = double.tryParse(e.getAttribute('tempo') ?? '');
      if (tempo != null && tempo > 0) return Tempo(tempo);
    }
    if (e.localName == 'metronome') {
      final parMinute = double.tryParse(e._texte('per-minute') ?? '');
      final unite = _enNoires[e._texte('beat-unit')];
      if (parMinute == null || parMinute <= 0 || unite == null) continue;
      return Tempo(parMinute * unite * (e.getElement('beat-unit-dot') == null ? 1 : 1.5));
    }
  }
  return null;
}

/// Toutes les parties partagent les mêmes mesures.
List<Mesure> _mesures(List<_Partie> parties) => parties.isEmpty
    ? const []
    : parties.reduce((a, b) => a.mesures.length >= b.mesures.length ? a : b).mesures;

/// Donne un `id` aux notes qui n'en ont pas, ou qui ont celui d'une autre.
/// La règle est la même dans l'atelier : `atelier/identifiants.py`.
class _Identifiants {
  _Identifiants(XmlElement racine)
    : _reserves = {for (final n in racine.findAllElements('note')) ?n.getAttribute('id')};

  final Set<String> _reserves;
  final _donnes = <String>{};

  String pour(XmlElement note, int partie, int mesure, int rang) {
    final ecrit = note.getAttribute('id');
    if (ecrit != null && ecrit.isNotEmpty && _donnes.add(ecrit)) return ecrit;
    var id = 't$partie-$mesure-$rang';
    while (_reserves.contains(id) || !_donnes.add(id)) {
      id += 'x';
    }
    return id;
  }
}

class _Partie {
  _Partie(this.rang, this._ids);

  final int rang;
  final _Identifiants _ids;
  final notes = <NoteLue>[];
  final mesures = <Mesure>[];
  final pedales = <Pedale>[];

  double _divisions = 1;
  int _temps = 4;
  int _unite = 4;
  double _debutMesure = 0;
  double _ici = 0;
  double _loin = 0;
  double _debutNote = 0;
  double? _debutPedale;

  void lire(XmlElement partie) {
    for (final mesure in partie.findElements('measure')) {
      _ici = _loin = _debutMesure;
      var rangNote = 0;
      for (final e in mesure.childElements) {
        switch (e.localName) {
          case 'attributes':
            _attributs(e);
          case 'backup':
            _ici = max(_debutMesure, _ici - _duree(e));
          case 'forward':
            _avancer(_duree(e));
          case 'direction':
            _direction(e);
          case 'note':
            _note(e, mesures.length + 1, ++rangNote);
        }
      }
      final attendue = _temps * 4 / _unite;
      final duree = _loin > _debutMesure ? _loin - _debutMesure : attendue;
      mesures.add(
        Mesure(
          numero: mesures.length + 1,
          debut: Beat(_debutMesure),
          duree: Beat(duree),
          temps: _temps,
          unite: _unite,
        ),
      );
      _debutMesure += duree;
    }
    if (_debutPedale != null) pedales.add((debut: _debutPedale!, fin: _debutMesure));
  }

  double _duree(XmlElement e) => double.parse(e._texte('duration') ?? '0') / _divisions;

  void _avancer(double duree) {
    _ici += duree;
    _loin = max(_loin, _ici);
  }

  void _attributs(XmlElement e) {
    final divisions = double.tryParse(e._texte('divisions') ?? '');
    if (divisions != null && divisions > 0) _divisions = divisions;
    final chiffrage = e.getElement('time');
    if (chiffrage == null) return;
    // Un chiffrage composé s'écrit « 3+2 ».
    final temps = chiffrage._texte('beats')?.split('+').map(int.tryParse).nonNulls ?? const [];
    final unite = int.tryParse(chiffrage._texte('beat-type') ?? '');
    if (temps.isEmpty || unite == null || unite <= 0) return;
    _temps = temps.reduce((a, b) => a + b);
    _unite = unite;
  }

  void _direction(XmlElement e) {
    final type = e.findAllElements('pedal').firstOrNull?.getAttribute('type');
    if (type == null) return;
    final decalage = (double.tryParse(e._texte('offset') ?? '') ?? 0) / _divisions;
    final heure = max(0.0, _ici + decalage);
    if (type == 'stop' || type == 'change') {
      if (_debutPedale != null) pedales.add((debut: _debutPedale!, fin: heure));
      _debutPedale = null;
    }
    if (type == 'start' || type == 'change') _debutPedale = heure;
  }

  void _note(XmlElement e, int mesure, int rangNote) {
    final petite = e.getElement('grace') != null;
    final duree = petite ? 0.0 : _duree(e);
    final accord = e.getElement('chord') != null;
    if (!accord) _debutNote = _ici;
    final hauteur = e.getElement('pitch');
    final id = _ids.pour(e, rang + 1, mesure, rangNote);
    if (hauteur != null && (petite || duree > 0)) {
      final liaisons = {for (final t in e.findElements('tie')) t.getAttribute('type')};
      notes.add(
        NoteLue(
          id: id,
          midi: _midi(hauteur),
          main: rang == 0 && (int.tryParse(e._texte('staff') ?? '') ?? 1) == 1
              ? Main.droite
              : Main.gauche,
          mesure: mesure,
          debut: _debutNote,
          duree: duree,
          petite: petite,
          commenceLiaison: liaisons.contains('start'),
          finitLiaison: liaisons.contains('stop'),
        ),
      );
    }
    if (!accord) _avancer(duree);
  }

  int _midi(XmlElement hauteur) =>
      (int.parse(hauteur._texte('octave')!) + 1) * 12 +
      _demiTons[hauteur._texte('step')]! +
      (double.tryParse(hauteur._texte('alter') ?? '') ?? 0).round();
}

extension on XmlElement {
  String? _texte(String enfant) => getElement(enfant)?.innerText.trim();
}
