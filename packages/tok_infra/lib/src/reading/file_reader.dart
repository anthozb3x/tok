import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:tok_domain/tok_domain.dart';
import 'package:xml/xml.dart';

import 'midi_reader.dart';
import 'musicxml_reader.dart';

/// Reads a `.musicxml`, a `.mxl` or a `.mid`, by its extension. The app reads files with the
/// Python atelier: this second reader checks it in the tests.
class FileReader implements SheetReader {
  const FileReader();

  @override
  ImportResult read(List<int> octets, String fileName) {
    if (octets.isEmpty) return const ImportFailure(FailureReason.empty);
    final title = p.basenameWithoutExtension(fileName);
    try {
      return switch (p.extension(fileName).toLowerCase()) {
        '.musicxml' || '.xml' => assemble(readMusicXml(decodeText(octets), title)),
        '.mxl' => assemble(readMusicXml(decodeText(_decompress(octets)), title)),
        '.mid' || '.midi' => assemble(readMidi(octets, title)),
        _ => const ImportFailure(FailureReason.unknownFormat),
      };
    } on Exception catch (e) {
      return ImportFailure(FailureReason.unreadable, '$e');
      // A damaged file may also cause a computation or index error.
      // ignore: avoid_catching_errors
    } on Error catch (e) {
      return ImportFailure(FailureReason.unreadable, '$e');
    }
  }

  List<int> _decompress(List<int> octets) {
    final archive = ZipDecoder().decodeBytes(octets);
    final index = archive.findFile('META-INF/container.xml');
    final path = index == null
        ? null
        : XmlDocument.parse(decodeText(index.content))
              .findAllElements('rootfile')
              .firstOrNull
              ?.getAttribute('full-path');
    final sheet = path != null
        ? archive.findFile(path)
        : archive.files
              .where((f) => !f.name.startsWith('META-INF') && f.name.contains('xml'))
              .firstOrNull;
    if (sheet == null) throw const FormatException('aucune partition dans le .mxl');
    return sheet.content;
  }
}

/// MusicXML is in UTF-8, or in UTF-16 with a byte order mark.
String decodeText(List<int> octets) {
  if (octets.length > 1 && (octets[0] == 0xFE || octets[0] == 0xFF)) {
    final (loud, weak) = octets[0] == 0xFE ? (0, 1) : (1, 0);
    return String.fromCharCodes([
      for (var i = 2; i + 1 < octets.length; i += 2) octets[i + loud] << 8 | octets[i + weak],
    ]);
  }
  return utf8.decode(octets, allowMalformed: true).replaceFirst('\uFEFF', '');
}
