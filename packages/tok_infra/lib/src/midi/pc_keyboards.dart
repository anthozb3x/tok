import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:tok_domain/tok_domain.dart';

/// Les touches de l'ordinateur, à leur place physique : Q à M sur un clavier français
/// donnent les blanches à partir du do, la rangée au-dessus donne les noires.
class PcKeyboard implements MutableSource {
  PcKeyboard(this._clock);

  static final _keys = {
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

  final Clock _clock;
  final _gestures = StreamController<Gesture>.broadcast(sync: true);
  final _pressed = <PhysicalKeyboardKey, Pitch>{};

  @override
  bool active = true;
  int _octave = 5;

  @override
  Stream<Gesture> get gestures => _gestures.stream;

  void open() => HardwareKeyboard.instance.addHandler(_receive);
  void close() => HardwareKeyboard.instance.removeHandler(_receive);

  bool _receive(KeyEvent e) {
    final pianoKey = e.physicalKey;
    if (e is KeyUpEvent) {
      final pitch = _pressed.remove(pianoKey);
      if (pitch != null) _gestures.add(NotePlayed.released(_clock.now, pitch));
      return false;
    }
    if (e is! KeyDownEvent || !active || _writing || _shortcut) return false;
    // Les deux premières touches du bas changent d'octave.
    if (pianoKey == PhysicalKeyboardKey.keyZ && _octave > 2) _octave--;
    if (pianoKey == PhysicalKeyboardKey.keyX && _octave < 8) _octave++;
    final rank = _keys[pianoKey];
    if (rank == null) return false;
    final pitch = _pressed[pianoKey] = Pitch(_octave * 12 + rank);
    _gestures.add(NotePlayed(_clock.now, pitch, Force.average, pressed: true));
    return false;
  }

  bool get _shortcut =>
      HardwareKeyboard.instance.isControlPressed ||
      HardwareKeyboard.instance.isMetaPressed ||
      HardwareKeyboard.instance.isAltPressed;

  bool get _writing {
    final here = FocusManager.instance.primaryFocus?.context;
    return here != null &&
        (here.widget is EditableText || here.findAncestorWidgetOfExactType<EditableText>() != null);
  }
}

/// La souris sur le clavier dessiné.
class ScreenKeyboard implements NoteSource {
  ScreenKeyboard(this._clock);

  final Clock _clock;
  final _gestures = StreamController<Gesture>.broadcast(sync: true);

  @override
  Stream<Gesture> get gestures => _gestures.stream;

  void press(int midi) =>
      _gestures.add(NotePlayed(_clock.now, Pitch(midi), Force.average, pressed: true));
  void release(int midi) => _gestures.add(NotePlayed.released(_clock.now, Pitch(midi)));
}
