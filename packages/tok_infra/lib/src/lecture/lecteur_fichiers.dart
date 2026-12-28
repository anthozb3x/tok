import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:tok_domaine/tok_domaine.dart';
import 'package:xml/xml.dart';

import 'lecteur_midi.dart';
import 'lecteur_musicxml.dart';

/// Lit un `.musicxml`, un `.mxl` ou un `.mid`, d'après son extension.
class LecteurFichiers implements LecteurPartition {
  const LecteurFichiers();

  @override
  ResultatImport lire(List<int> octets, String nomFichier) {
    if (octets.isEmpty) return const EchecImport(RaisonEchec.vide);
    final titre = p.basenameWithoutExtension(nomFichier);
    try {
      return switch (p.extension(nomFichier).toLowerCase()) {
        '.musicxml' || '.xml' => assembler(lireMusicXml(decoderTexte(octets), titre)),
        '.mxl' => assembler(lireMusicXml(decoderTexte(_decompresser(octets)), titre)),
        '.mid' || '.midi' => assembler(lireMidi(octets, titre)),
        _ => const EchecImport(RaisonEchec.formatInconnu),
      };
    } on Exception catch (e) {
      return EchecImport(RaisonEchec.illisible, '$e');
      // Un fichier abîmé peut aussi déclencher une erreur de calcul ou d'indice.
      // ignore: avoid_catching_errors
    } on Error catch (e) {
      return EchecImport(RaisonEchec.illisible, '$e');
    }
  }

  List<int> _decompresser(List<int> octets) {
    final archive = ZipDecoder().decodeBytes(octets);
    final index = archive.findFile('META-INF/container.xml');
    final chemin = index == null
        ? null
        : XmlDocument.parse(decoderTexte(index.content))
              .findAllElements('rootfile')
              .firstOrNull
              ?.getAttribute('full-path');
    final partition = chemin != null
        ? archive.findFile(chemin)
        : archive.files
              .where((f) => !f.name.startsWith('META-INF') && f.name.contains('xml'))
              .firstOrNull;
    if (partition == null) throw const FormatException('aucune partition dans le .mxl');
    return partition.content;
  }
}

/// MusicXML est en UTF-8, ou en UTF-16 avec une marque d'ordre.
String decoderTexte(List<int> octets) {
  if (octets.length > 1 && (octets[0] == 0xFE || octets[0] == 0xFF)) {
    final (fort, faible) = octets[0] == 0xFE ? (0, 1) : (1, 0);
    return String.fromCharCodes([
      for (var i = 2; i + 1 < octets.length; i += 2) octets[i + fort] << 8 | octets[i + faible],
    ]);
  }
  return utf8.decode(octets, allowMalformed: true).replaceFirst('\uFEFF', '');
}
