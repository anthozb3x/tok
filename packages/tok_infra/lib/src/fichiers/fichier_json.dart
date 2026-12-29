import 'dart:convert';
import 'dart:io';

/// Un fichier JSON écrit d'un coup : on prépare une copie, puis elle prend la place.
/// Couper le courant laisse l'ancienne version ou la nouvelle, jamais un mélange.
class FichierJson {
  FichierJson(String chemin) : _fichier = File(chemin);

  final File _fichier;
  Future<void> _ecriture = Future.value();

  /// `null` s'il n'existe pas encore. Lève une [FormatException] s'il est abîmé.
  Future<Object?> lire() async {
    await _ecriture;
    if (!_fichier.existsSync()) return null;
    return jsonDecode(await _fichier.readAsString()) as Object?;
  }

  /// Les écritures se suivent dans l'ordre demandé.
  Future<void> ecrire(Object contenu) => _ecriture = _ecriture.catchError((_) {}).then((_) async {
    await _fichier.parent.create(recursive: true);
    final neuf = File('${_fichier.path}.neuf');
    await neuf.writeAsString(jsonEncode(contenu), flush: true);
    await neuf.rename(_fichier.path);
  });

  /// Met un fichier illisible de côté et rend sa nouvelle place.
  Future<String?> mettreDeCote() async {
    if (!_fichier.existsSync()) return null;
    var cote = '${_fichier.path}.abime';
    for (var i = 2; File(cote).existsSync(); i++) {
      cote = '${_fichier.path}.abime$i';
    }
    await _fichier.rename(cote);
    return cote;
  }
}
