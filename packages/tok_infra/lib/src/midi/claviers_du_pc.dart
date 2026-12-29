import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:tok_domaine/tok_domaine.dart';

/// Les touches de l'ordinateur, à leur place physique : Q à M sur un clavier français
/// donnent les blanches à partir du do, la rangée au-dessus donne les noires.
class ClavierDuPc implements SourceCoupable {
  ClavierDuPc(this._horloge);

  static final _touches = {
    PhysicalKeyboardKey.keyA: 0,
    PhysicalKeyboardKey.keyW: 1,
    PhysicalKeyboardKey.keyS: 2,
    PhysicalKeyboardKey.keyE: 3,
    PhysicalKeyboardKey.keyD: 4,
    PhysicalKeyboardKey.keyF: 5,
    PhysicalKeyboardKey.keyT: 6,
    PhysicalKeyboardKey.keyG: 7,
    PhysicalKeyboardKey.keyY: 8,
    PhysicalKeyboardKey.keyH: 9,
    PhysicalKeyboardKey.keyU: 10,
    PhysicalKeyboardKey.keyJ: 11,
    PhysicalKeyboardKey.keyK: 12,
    PhysicalKeyboardKey.keyO: 13,
    PhysicalKeyboardKey.keyL: 14,
    PhysicalKeyboardKey.keyP: 15,
    PhysicalKeyboardKey.semicolon: 16,
  };

  final Horloge _horloge;
  final _gestes = StreamController<Geste>.broadcast(sync: true);
  final _enfoncees = <PhysicalKeyboardKey, Hauteur>{};

  @override
  bool actif = true;
  int _octave = 5;

  @override
  Stream<Geste> get gestes => _gestes.stream;

  void ouvrir() => HardwareKeyboard.instance.addHandler(_recevoir);
  void fermer() => HardwareKeyboard.instance.removeHandler(_recevoir);

  bool _recevoir(KeyEvent e) {
    final touche = e.physicalKey;
    if (e is KeyUpEvent) {
      final hauteur = _enfoncees.remove(touche);
      if (hauteur != null) _gestes.add(NoteJouee.relachee(_horloge.maintenant, hauteur));
      return false;
    }
    if (e is! KeyDownEvent || !actif || _enTrainDEcrire || _raccourci) return false;
    // Les deux premières touches du bas changent d'octave.
    if (touche == PhysicalKeyboardKey.keyZ && _octave > 2) _octave--;
    if (touche == PhysicalKeyboardKey.keyX && _octave < 8) _octave++;
    final rang = _touches[touche];
    if (rang == null) return false;
    final hauteur = _enfoncees[touche] = Hauteur(_octave * 12 + rang);
    _gestes.add(NoteJouee(_horloge.maintenant, hauteur, Force.moyenne, enfoncee: true));
    return false;
  }

  bool get _raccourci =>
      HardwareKeyboard.instance.isControlPressed ||
      HardwareKeyboard.instance.isMetaPressed ||
      HardwareKeyboard.instance.isAltPressed;

  bool get _enTrainDEcrire {
    final ici = FocusManager.instance.primaryFocus?.context;
    return ici != null &&
        (ici.widget is EditableText || ici.findAncestorWidgetOfExactType<EditableText>() != null);
  }
}

/// La souris sur le clavier dessiné.
class ClavierDeLEcran implements SourceNotes {
  ClavierDeLEcran(this._horloge);

  final Horloge _horloge;
  final _gestes = StreamController<Geste>.broadcast(sync: true);

  @override
  Stream<Geste> get gestes => _gestes.stream;

  void enfoncer(int midi) =>
      _gestes.add(NoteJouee(_horloge.maintenant, Hauteur(midi), Force.moyenne, enfoncee: true));
  void relacher(int midi) => _gestes.add(NoteJouee.relachee(_horloge.maintenant, Hauteur(midi)));
}
