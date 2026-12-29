import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Ce que Tok livre et que Flutter ne connaît pas : sons, polices, Verovio.
const _books = {
  'Tok, sons du piano (Salamander Grand Piano)': 'assets/sons/CREDITS.md',
  'Tok, police Bricolage Grotesque':
      'packages/tok_design/fonts/licences/OFL-BricolageGrotesque.txt',
  'Tok, police Onest': 'packages/tok_design/fonts/licences/OFL-Onest.txt',
  'Tok, police Leipzig': 'packages/tok_design/fonts/licences/OFL-Leipzig.txt',
  'Tok, dessin des partitions (Verovio)': 'assets/licences/verovio.txt',
  'Tok, atelier (Python et PyInstaller)': 'assets/licences/python.txt',
};

void registerLicenses() => LicenseRegistry.addLicense(() async* {
  for (final MapEntry(key: name, value: file) in _books.entries) {
    yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString(file));
  }
});
