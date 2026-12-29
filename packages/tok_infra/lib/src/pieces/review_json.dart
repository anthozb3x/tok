import 'package:tok_domain/tok_domain.dart';

import '../files/saved_names.dart';

/// Reads `controle.json`. Throws a [FormatException] if it is damaged.
Checkup readReviewJson(Object? content) => switch (content) {
  null => const Checkup(),
  {'doutes': final List<dynamic> doubts} => Checkup(
    [for (final d in doubts) _read(d)],
    [
      for (final p in content['pages'] as List<dynamic>? ?? const [])
        if (p is int) p,
    ],
  ),
  _ => throw const FormatException('controle.json abîmé'),
};

Doubt _read(dynamic d) => switch (d) {
  {
    'genre': final String kind,
    'mesure': final int measure,
    'main': final String hand,
    'statut': final String status,
  } =>
    Doubt(
      kind: savedDoubtKind.read(kind) ?? DoubtKind.reported,
      measure: measure,
      hand: savedHand.read(hand) ?? Hand.right,
      status: savedDoubtStatus.read(status) ?? DoubtStatus.toVerify,
      found: _beat(d['trouve']),
      expected: _beat(d['attendu']),
      note: switch (d['note']) {
        final String id when id.isNotEmpty => NoteId(id),
        _ => null,
      },
    ),
  _ => throw const FormatException('doute abîmé'),
};

Beat? _beat(Object? v) => v is num && v >= 0 ? Beat(v) : null;

Map<String, Object> writeReviewJson(Checkup checkup) => {
  'version': 1,
  if (checkup.pages.isNotEmpty) 'pages': checkup.pages,
  'doutes': [
    for (final d in checkup.doubts)
      {
        'genre': savedDoubtKind[d.kind]!,
        'mesure': d.measure,
        'main': savedHand[d.hand]!,
        'statut': savedDoubtStatus[d.status]!,
        'trouve': ?d.found?.value,
        'attendu': ?d.expected?.value,
        'note': ?d.note?.value,
      },
  ],
};
