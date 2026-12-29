import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What Tok ships that Flutter does not know about: sounds, fonts, Verovio.
const _books = {
  'Tok, piano sounds (Salamander Grand Piano)': 'assets/sons/CREDITS.md',
  'Tok, Bricolage Grotesque font': 'packages/tok_design/fonts/licences/OFL-BricolageGrotesque.txt',
  'Tok, Onest font': 'packages/tok_design/fonts/licences/OFL-Onest.txt',
  'Tok, Leipzig font': 'packages/tok_design/fonts/licences/OFL-Leipzig.txt',
  'Tok, sheet music drawing (Verovio)': 'assets/licences/verovio.txt',
  'Tok, atelier (Python and PyInstaller)': 'assets/licences/python.txt',
};

void registerLicenses() => LicenseRegistry.addLicense(() async* {
  for (final MapEntry(key: name, value: file) in _books.entries) {
    yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString(file));
  }
});
