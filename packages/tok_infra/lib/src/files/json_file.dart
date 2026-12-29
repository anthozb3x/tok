import 'dart:convert';
import 'dart:io';

/// Un fichier JSON écrit d'un coup : on prépare une copie, puis elle prend la place.
/// Couper le courant laisse l'ancienne version ou la nouvelle, jamais un mélange.
class JsonFile {
  JsonFile(String path) : _file = File(path);

  final File _file;
  Future<void> _role = Future.value();

  /// `null` s'il n'existe pas encore. Lève une [FormatException] s'il est abîmé.
  Future<Object?> read() async {
    await _role;
    if (!_file.existsSync()) return null;
    return jsonDecode(await _file.readAsString()) as Object?;
  }

  /// Les écritures se suivent dans l'ordre demandé.
  Future<void> write(Object content) => _role = _role.catchError((_) {}).then((_) async {
    await _file.parent.create(recursive: true);
    final pristine = File('${_file.path}.neuf');
    await pristine.writeAsString(jsonEncode(content), flush: true);
    await pristine.rename(_file.path);
  });

  /// Met un fichier illisible de côté et rend sa nouvelle place.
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
