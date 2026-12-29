import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:tok_domain/tok_domain.dart';

import '../files/saved_names.dart';

/// Launches the Python atelier and reads what it says, one JSON line at a time.
class AtelierProcess implements Atelier {
  const AtelierProcess(this.command, {this.workingFolder});

  /// For example `['python3', '-m', 'atelier']`, or the shipped executable.
  final List<String> command;
  final String? workingFolder;

  @override
  Job import(String file, {required String to, bool replace = false}) =>
      _launch(['importer', file, '--vers', to, if (replace) '--remplacer'], to);

  @override
  Job redraw(String folder) => _launch(['redessiner', folder], folder);

  @override
  Job readPhotos(List<String> photos, {required String to, required List<String> reader}) =>
      _launch(['lire-photo', ...photos, '--vers', to, '--lecteur', jsonEncode(reader)], to);

  @override
  Job correct(String folder, {required int measure, required List<Correction> gestures}) =>
      _launch([
        'corriger',
        folder,
        '--mesure',
        '$measure',
        '--gestes',
        jsonEncode([for (final g in gestures) _describe(g)]),
      ], folder);

  @override
  Job cancel(String folder) => _launch(['annuler', folder], folder);

  static Map<String, Object?> _describe(Correction c) => switch (c) {
    ChangeNote(:final pitch, :final duration) => {
      'geste': 'changer',
      'id': c.id.value,
      'midi': ?pitch?.midi,
      'duree': ?duration?.value,
    },
    PutRest() => {'geste': 'silence', 'id': c.id.value},
    DeleteNote() => {'geste': 'supprimer', 'id': c.id.value},
    AddNote(:final after, :final pitch, :final duration) => {
      'geste': 'ajouter',
      'id': c.id.value,
      'apres': after.value,
      'midi': pitch.midi,
      'duree': duration.value,
    },
  };

  Job _launch(List<String> arguments, String folder) => _ProcessJob(this, arguments, folder);
}

class _ProcessJob implements Job {
  _ProcessJob(this._atelier, this._arguments, this._folder) {
    end = _execute();
  }

  final AtelierProcess _atelier;
  final List<String> _arguments;
  final String _folder;
  final _stageProgress = StreamController<StageProgress>.broadcast();
  Process? _process;
  bool _cancelled = false;
  ImportFailure? _failure;

  @override
  Stream<StageProgress> get stageProgress => _stageProgress.stream;

  @override
  late final Future<ImportFailure?> end;

  @override
  void cancel() {
    _cancelled = true;
    _process?.kill();
  }

  Future<ImportFailure?> _execute() async {
    try {
      final process = _process = await Process.start(
        _atelier.command.first,
        [..._atelier.command.skip(1), ..._arguments],
        workingDirectory: _atelier.workingFolder,
        environment: const {'PYTHONIOENCODING': 'utf-8'},
      );
      if (_cancelled) process.kill();
      final mistakes = process.stderr.transform(const Utf8Decoder(allowMalformed: true)).join();
      await process.stdout
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter())
          .forEach(_line);
      final code = await process.exitCode;
      if (_cancelled) {
        _eraseStaging();
        return const ImportFailure(FailureReason.cancelled);
      }
      if (_failure != null) return _failure;
      return code == 0 ? null : ImportFailure(FailureReason.unreadable, await mistakes);
    } on ProcessException catch (e) {
      return ImportFailure(FailureReason.atelierMissing, '$e');
    } on IOException catch (e) {
      return ImportFailure(FailureReason.unreadable, '$e');
    } finally {
      await _stageProgress.close();
    }
  }

  void _line(String line) {
    final Object? read;
    try {
      read = jsonDecode(line);
    } on FormatException {
      return;
    }
    switch (read) {
      case {'erreur': final String code}:
        final reason = savedFailureReason.read(code) ?? FailureReason.unreadable;
        _failure = ImportFailure(reason, '${read['detail'] ?? code}');
      case {'etape': final String stage, 'fait': final int done, 'total': final int total}:
        _stageProgress.add((stage: stage, done: done, total: total));
    }
  }

  /// On Windows, a killed process tidies nothing behind it.
  void _eraseStaging() {
    final staging = Directory(p.join(p.dirname(_folder), '.${p.basename(_folder)}.chantier'));
    try {
      if (staging.existsSync()) staging.deleteSync(recursive: true);
    } on FileSystemException {
      // The next import of this piece will erase it.
    }
  }
}
