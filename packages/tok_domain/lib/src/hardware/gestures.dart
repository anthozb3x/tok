import 'package:meta/meta.dart';

import '../play/play_values.dart';
import '../sheet/piece.dart';
import '../sheet/values.dart';

/// Ce que font les mains et le pied sur un clavier, à une heure donnée.
@immutable
sealed class Gesture {
  const Gesture(this.time);
  final Duration time;
}

/// Une touche enfoncée ou relâchée.
final class NotePlayed extends Gesture {
  const NotePlayed(super.time, this.pitch, this.force, {required this.pressed});

  const NotePlayed.released(Duration time, Pitch pitch)
    : this(time, pitch, Force.average, pressed: false);

  final Pitch pitch;
  final Force force;
  final bool pressed;
}

final class PedalPlayed extends Gesture {
  const PedalPlayed(super.time, {required this.pressed});
  final bool pressed;
}

/// D'où viennent les notes : clavier MIDI, clavier du PC, souris ou partie enregistrée.
abstract interface class NoteSource {
  Stream<Gesture> get gestures;
}

/// Une source que l'utilisateur peut couper dans les réglages, comme le clavier du PC.
abstract interface class MutableSource implements NoteSource {
  set active(bool active);
}

/// Un clavier branché à l'ordinateur.
@immutable
class MidiKeyboard {
  const MidiKeyboard(this.id, this.name);
  final String id;
  final String name;

  @override
  bool operator ==(Object other) => other is MidiKeyboard && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

@immutable
sealed class HardwareEvent {
  const HardwareEvent(this.keyboard);
  final MidiKeyboard keyboard;
}

/// Tok écoute ce clavier.
final class KeyboardPlugged extends HardwareEvent {
  const KeyboardPlugged(super.keyboard);
}

/// Le clavier écouté n'est plus là.
final class KeyboardUnplugged extends HardwareEvent {
  const KeyboardUnplugged(super.keyboard);
}

/// Les claviers MIDI de l'ordinateur. Un seul est écouté à la fois.
abstract interface class MidiInput implements NoteSource {
  List<MidiKeyboard> get keyboards;
  MidiKeyboard? get active;
  Stream<HardwareEvent> get events;

  /// Commence à surveiller les claviers. [prefere] est l'`id` du dernier choisi.
  Future<void> open({String? preferred});
  Future<void> choose(MidiKeyboard keyboard);
  Future<void> close();
}

/// Les touches d'un vrai clavier, de la plus grave à la plus aiguë.
@immutable
class KeyboardRange {
  KeyboardRange(this.low, this.high) {
    if (high.midi - low.midi < minimum) throw ArgumentError('clavier trop petit');
  }

  const KeyboardRange._(this.low, this.high);

  /// 61 touches, du do grave au do aigu.
  static const complete = KeyboardRange._(Pitch.lowC, Pitch.highC);

  /// Un clavier a au moins deux octaves.
  static const minimum = 24;

  final Pitch low;
  final Pitch high;

  int get keys => high.midi - low.midi + 1;

  /// Combien de ces notes demandent une touche que ce clavier n'a pas.
  int missing(Iterable<Note> notes) => notes.where((n) => !includes(n.pitch)).length;

  bool includes(Pitch h) => h.midi >= low.midi && h.midi <= high.midi;

  @override
  bool operator ==(Object other) =>
      other is KeyboardRange && other.low == low && other.high == high;
  @override
  int get hashCode => Object.hash(low, high);
}
