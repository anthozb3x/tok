import 'dart:convert';

import 'package:tok_domain/tok_domain.dart';

import '../files/saved_names.dart';

/// The version of `morceau.json` the app understands.
const pieceVersion = 1;

typedef ParsedPiece = ({Piece piece, bool drawings});

/// Reads the atelier's `morceau.json`. Throws a [FormatException] if it is damaged.
ParsedPiece readPieceJson(String text) {
  if (jsonDecode(text) case {
    'version': pieceVersion,
    'titre': final String title,
    'compositeur': final String composer,
    'tempo': final num tempo,
    'dessins': final bool drawings,
    'mesures': final List<dynamic> measures,
    'notes': final List<dynamic> notes,
  }) {
    final piece = Piece(
      title: title,
      composer: composer,
      tempo: Tempo(tempo),
      measures: measures.map(_measure).toList(),
      notes: notes.map(_note).toList(),
    );
    return (piece: piece, drawings: drawings);
  }
  throw const FormatException('morceau.json ne suit pas le schéma');
}

Measure _measure(dynamic m) => switch (m) {
  {
    'numero': final int number,
    'debut': final num start,
    'duree': final num duration,
    'temps': final int beats,
    'unite': final int unit,
  } =>
    Measure(number: number, start: Beat(start), duration: Beat(duration), beats: beats, unit: unit),
  _ => throw const FormatException('mesure abîmée'),
};

Note _note(dynamic n) => switch (n) {
  {
    'id': final String id,
    'midi': final int midi,
    'main': final String hand,
    'mesure': final int measure,
    'debut': final num start,
    'duree': final num duration,
  } =>
    Note(
      id: NoteId(id),
      pitch: Pitch(midi),
      hand: savedHand.read(hand) ?? (throw const FormatException('main inconnue')),
      measure: measure,
      start: Beat(start),
      duration: Beat(duration),
      resonance: switch (n['resonance']) {
        final num r => Beat(r),
        _ => null,
      },
      grace: n['petite'] == true,
      tied: [for (final l in n['liees'] as List<dynamic>? ?? const []) NoteId('$l')],
    ),
  _ => throw const FormatException('note abîmée'),
};
