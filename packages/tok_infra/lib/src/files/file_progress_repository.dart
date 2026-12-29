import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:tok_domain/tok_domain.dart';

import 'json_file.dart';
import 'saved_names.dart';

/// Un fichier par morceau dans `progression/`, et `temps.json` à côté.
class FileProgressRepository implements ProgressRepository {
  FileProgressRepository(this.folder);

  static const version = 2;

  final String folder;
  final _files = <String, JsonFile>{};

  @override
  final damaged = <String>[];

  JsonFile _file(String path) => _files.putIfAbsent(path, () => JsonFile(p.join(folder, path)));
  JsonFile _disc(PieceId id) => _file(p.join('progression', '${id.value}.json'));
  JsonFile get _tracking => _file('temps.json');

  /// Lit un fichier avec [lire]. Illisible, il est mis de côté et signalé.
  Future<T> _open<T>(JsonFile file, T empty, T Function(Map<String, dynamic>) read) async {
    try {
      return switch (await file.read()) {
        null => empty,
        final Map<String, dynamic> content => read(content),
        _ => throw const FormatException('objet attendu'),
      };
    } on FormatException {
      final side = await file.putAside();
      if (side != null) damaged.add(side);
      return empty;
    }
  }

  @override
  Future<Disc> read(PieceId id, {required int passages}) =>
      _open(_disc(id), Disc(passages), (content) {
        final takes = switch (content) {
          {'version': version, 'prises': final Map<String, dynamic> takes} => takes,
          {'version': 1, 'passages': final List<dynamic> old} => _fromV1(old),
          _ => throw const FormatException('version inconnue'),
        };
        return Disc(passages, {
          for (final MapEntry(:key, :value) in takes.entries)
            int.parse(key): _groove(int.parse(key), value),
        });
      });

  /// La version 1 gardait une liste, sans la main ni le tempo.
  Map<String, dynamic> _fromV1(List<dynamic> old) => {
    for (final a in old)
      if (a case {'numero': final int number})
        '$number': {
          'mains': savedPlayedHands[PlayedHands.right],
          'vitesse': Speed.initial.percent,
          ...a,
        },
  };

  Groove _groove(int passage, dynamic content) {
    if (content
        case {
          'score': final int score,
          'mains': final String hands,
          'vitesse': final int speed,
          'intensites': final List<dynamic> velocities,
          'date': final String date,
        }
        when Speed.min <= speed && speed <= Speed.max && score >= 0 && score <= 100) {
      return Groove(
        Take(
          passage: passage,
          score: Score(score),
          hands: savedPlayedHands.read(hands) ?? PlayedHands.right,
          speed: Speed(speed - speed % Speed.steps),
          velocities: [for (final i in velocities) Force((i as num).toDouble())],
        ),
        DateTime.parse(date),
      );
    }
    throw const FormatException('prise abîmée');
  }

  @override
  Future<void> keep(PieceId id, Disc disc) => _disc(id).write({
    'version': version,
    'prises': {
      for (final MapEntry(:key, value: Groove(:take, :date)) in disc.grooves.entries)
        '$key': {
          'score': take.score.value,
          'mains': savedPlayedHands[take.hands],
          'vitesse': take.speed.percent,
          'intensites': [for (final i in take.velocities) double.parse(i.value.toStringAsFixed(3))],
          'date': date.toIso8601String(),
        },
    },
  });

  @override
  Future<void> forget(PieceId id) async {
    final file = File(p.join(folder, 'progression', '${id.value}.json'));
    if (file.existsSync()) await file.delete();
    if (await lastPiece() == id) await _editTracking(removed: 'dernier');
  }

  Future<Map<String, dynamic>> _readTracking() =>
      _open(_tracking, <String, dynamic>{}, (content) => content);

  Future<void> _editTracking({Map<String, dynamic> changes = const {}, String? removed}) async {
    final content = {...await _readTracking(), 'version': version, ...changes};
    await _tracking.write(content..remove(removed));
  }

  @override
  Future<PlayTime> playTime() async => PlayTime({
    if (await _readTracking() case {'jours': final Map<String, dynamic> days})
      for (final MapEntry(:key, :value) in days.entries)
        if ((DateTime.tryParse(key), value) case (final DateTime day, final int seconds))
          day: Duration(seconds: seconds),
  });

  @override
  Future<void> addTime(DateTime date, Duration duration) async {
    final playTime = (await this.playTime()).add(date, duration);
    await _editTracking(
      changes: {
        'jours': {
          for (final MapEntry(:key, :value) in playTime.days.entries)
            key.toIso8601String().substring(0, 10): value.inSeconds,
        },
      },
    );
  }

  @override
  Future<PieceId?> lastPiece() async => switch (await _readTracking()) {
    {'dernier': final String id} => PieceId(id),
    _ => null,
  };

  @override
  Future<void> holdLast(PieceId id) => _editTracking(changes: {'dernier': id.value});
}
