import 'package:meta/meta.dart';

import '../play/play_values.dart';
import '../sheet/piece.dart';
import '../sheet/values.dart';

/// What hands and feet do on a keyboard, at a given time.
@immutable
sealed class Gesture {
  const Gesture(this.time);
  final Duration time;
}

/// A key pressed or released.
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

/// Where notes come from: MIDI keyboard, PC keyboard, mouse or recorded run.
abstract interface class NoteSource {
  Stream<Gesture> get gestures;
}

/// A source the user can turn off in the settings, like the PC keyboard.
abstract interface class MutableSource implements NoteSource {
  set active(bool active);
}

/// A keyboard plugged into the computer.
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

/// Tok listens to this keyboard.
final class KeyboardPlugged extends HardwareEvent {
  const KeyboardPlugged(super.keyboard);
}

/// The keyboard listened to is gone.
final class KeyboardUnplugged extends HardwareEvent {
  const KeyboardUnplugged(super.keyboard);
}

/// The computer's MIDI keyboards. Only one is listened to at a time.
abstract interface class MidiInput implements NoteSource {
  List<MidiKeyboard> get keyboards;
  MidiKeyboard? get active;
  Stream<HardwareEvent> get events;

  /// Starts watching the keyboards. [preferred] is the `id` of the last one chosen.
  Future<void> open({String? preferred});
  Future<void> choose(MidiKeyboard keyboard);
  Future<void> close();
}

/// The keys of a real keyboard, from the lowest to the highest.
@immutable
class KeyboardRange {
  KeyboardRange(this.low, this.high) {
    if (high.midi - low.midi < minimum) throw ArgumentError('clavier trop petit');
  }

  const KeyboardRange._(this.low, this.high);

  /// 61 keys, from low C to high C.
  static const complete = KeyboardRange._(Pitch.lowC, Pitch.highC);

  /// A keyboard has at least two octaves.
  static const minimum = 24;

  final Pitch low;
  final Pitch high;

  int get keys => high.midi - low.midi + 1;

  /// How many of these notes need a key this keyboard does not have.
  int missing(Iterable<Note> notes) => notes.where((n) => !includes(n.pitch)).length;

  bool includes(Pitch h) => h.midi >= low.midi && h.midi <= high.midi;

  @override
  bool operator ==(Object other) =>
      other is KeyboardRange && other.low == low && other.high == high;
  @override
  int get hashCode => Object.hash(low, high);
}
