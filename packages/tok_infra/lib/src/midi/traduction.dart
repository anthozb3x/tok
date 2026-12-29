import 'package:tok_domaine/tok_domaine.dart';

/// Un message MIDI en geste, ou `null` s'il ne concerne pas Tok.
Geste? traduireMidi(List<int> message, Duration heure) {
  if (message.length < 3) return null;
  final [statut, a, b, ...] = message;
  if (a > 127 || b > 127) return null;
  return switch (statut & 0xF0) {
    // Une force de 0 est une façon de relâcher.
    0x90 when b > 0 => NoteJouee(heure, Hauteur(a), Force(b / 127), enfoncee: true),
    0x90 || 0x80 => NoteJouee.relachee(heure, Hauteur(a)),
    0xB0 when a == 64 => PedaleJouee(heure, enfoncee: b >= 64),
    _ => null,
  };
}
