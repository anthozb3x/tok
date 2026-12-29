import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Ce que Tok livre et que Flutter ne connaît pas : sons, polices, Verovio.
const _livres = {
  'Tok, sons du piano (Salamander Grand Piano)': 'assets/sons/CREDITS.md',
  'Tok, police Bricolage Grotesque':
      'packages/tok_design/fonts/licences/OFL-BricolageGrotesque.txt',
  'Tok, police Onest': 'packages/tok_design/fonts/licences/OFL-Onest.txt',
  'Tok, police Leipzig': 'packages/tok_design/fonts/licences/OFL-Leipzig.txt',
  'Tok, dessin des partitions (Verovio)': 'assets/licences/verovio.txt',
  'Tok, atelier (Python et PyInstaller)': 'assets/licences/python.txt',
};

void declarerLesLicences() => LicenseRegistry.addLicense(() async* {
  for (final MapEntry(key: nom, value: fichier) in _livres.entries) {
    yield LicenseEntryWithLineBreaks([nom], await rootBundle.loadString(fichier));
  }
});
