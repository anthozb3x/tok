import 'dart:convert';
import 'dart:io';

/// A JSON file written in one go: a copy is prepared, then takes its place. A power cut leaves
/// the old version or the new one, never a mix.
class JsonFile {
  JsonFile(String path) : _file = File(path);

  final File _file;
  Future<void> _role = Future.value();

  /// `null` if it does not exist yet. Throws a [FormatException] if it is damaged.
  Future<Object?> read() async {
    await _role;
    if (!_file.existsSync()) return null;
    return jsonDecode(await _file.readAsString()) as Object?;
  }

  /// Writes follow each other in the order asked.
  Future<void> write(Object content) => _role = _role.catchError((_) {}).then((_) async {
    await _file.parent.create(recursive: true);
    final pristine = File('${_file.path}.neuf');
    await pristine.writeAsString(jsonEncode(content), flush: true);
    await pristine.rename(_file.path);
  });

  /// Sets an unreadable file aside and returns its new place.
  Future<String?> putAside() async {
    if (!_file.existsSync()) return null;
    var side = '${_file.path}.abime';
    for (var i = 2; File(side).existsSync(); i++) {
      side = '${_file.path}.abime$i';
    }
    await _file.rename(side);
    return side;
  }
}
