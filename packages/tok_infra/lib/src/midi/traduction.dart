import 'package:tok_domain/tok_domain.dart';

/// Un message MIDI en geste, ou `null` s'il ne concerne pas Tok.
Gesture? translateMidi(List<int> message, Duration time) {
  if (message.length < 3) return null;
  final [status, a, b, ...] = message;
  if (a > 127 || b > 127) return null;
  return switch (status & 0xF0) {
    // Une force de 0 est une façon de relâcher.
    0x90 when b > 0 => NotePlayed(time, Pitch(a), Force(b / 127), pressed: true),
    0x90 || 0x80 => NotePlayed.released(time, Pitch(a)),
    0xB0 when a == 64 => PedalPlayed(time, pressed: b >= 64),
    _ => null,
  };
}
