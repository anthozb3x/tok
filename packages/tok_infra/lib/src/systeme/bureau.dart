import 'package:file_selector/file_selector.dart';
import 'package:tok_domaine/tok_domaine.dart';
import 'package:url_launcher/url_launcher.dart';

class SelecteurDuSysteme implements SelecteurDeFichiers {
  const SelecteurDuSysteme();

  @override
  Future<String?> choisir({required String quoi, required List<String> extensions}) async {
    final fichier = await openFile(
      acceptedTypeGroups: [XTypeGroup(label: quoi, extensions: extensions)],
    );
    return fichier?.path;
  }
}

class OuvreurDuSysteme implements Ouvreur {
  const OuvreurDuSysteme();

  @override
  Future<void> dossier(String chemin) => launchUrl(Uri.directory(chemin));

  @override
  Future<void> adresse(String url) => launchUrl(Uri.parse(url));
}
