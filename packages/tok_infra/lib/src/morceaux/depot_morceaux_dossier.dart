import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:tok_domaine/tok_domaine.dart';

import '../fichiers/fichier_json.dart';
import 'controle_json.dart';
import 'morceau_json.dart';

/// Les fichiers d'un morceau livré avec l'app, par chemin dans son dossier.
typedef Exemple = Future<Map<String, List<int>>> Function();

/// Un dossier par morceau, dans `morceaux/`, tel que l'atelier les écrit.
class DepotMorceauxDossier implements DepotMorceaux {
  DepotMorceauxDossier(this._donnees, this._atelier, {this.exemples = const {}});

  final String _donnees;
  final Atelier _atelier;
  final Map<String, Exemple> exemples;

  /// Ce que Tok sait de l'origine d'un morceau, à côté des fichiers de l'atelier.
  static const _origine = 'origine.json';
  static const _controle = 'controle.json';

  @override
  String get dossier => _donnees;
  String get _racine => p.join(_donnees, 'morceaux');
  String _chemin(IdMorceau id, [String fichier = '']) =>
      p.normalize(p.join(_racine, id.valeur, fichier));

  @override
  Future<List<FicheMorceau>> lister() async {
    final racine = Directory(_racine);
    if (!racine.existsSync()) return const [];
    final fiches = <FicheMorceau>[];
    await for (final d in racine.list()) {
      final nom = p.basename(d.path);
      if (d is! Directory || nom.startsWith('.')) continue;
      final fiche = await _fiche(IdMorceau(nom));
      if (fiche != null) fiches.add(fiche);
    }
    return fiches..sort((a, b) => a.titre.toLowerCase().compareTo(b.titre.toLowerCase()));
  }

  Future<MorceauLu?> _lire(IdMorceau id) async {
    try {
      return lireMorceauJson(await File(_chemin(id, 'morceau.json')).readAsString());
    } on IOException {
      return null;
    } on FormatException {
      return null;
      // Une valeur impossible dans le fichier, comme une hauteur de 200.
      // ignore: avoid_catching_errors
    } on ArgumentError {
      return null;
    }
  }

  Future<FicheMorceau?> _fiche(IdMorceau id) async {
    final morceau = (await _lire(id))?.morceau;
    if (morceau == null) return null;
    return FicheMorceau(
      id: id,
      titre: morceau.titre,
      compositeur: morceau.compositeur,
      mesures: morceau.mesures.length,
      passages: morceau.passages.length,
      mains: morceau.mains.length,
      doutes: (await _relecture(id)).aVerifier.length,
      surPapier: _fichiers(id, 'photos').isNotEmpty,
    );
  }

  @override
  Future<MorceauOuvert?> ouvrir(IdMorceau id) async {
    final lu = await _lire(id);
    if (lu == null) return null;
    Future<List<String>> dessins(String genre) => Future.wait([
      for (final passage in lu.morceau.passages)
        File(_chemin(id, p.join(genre, '${passage.numero.toString().padLeft(2, '0')}.svg')))
            .readAsString(),
    ]);
    var dessine = const DessinsDuMorceau();
    try {
      if (lu.dessins) {
        dessine = DessinsDuMorceau(
          rubans: await dessins('ruban'),
          pages: await dessins('passages'),
        );
      }
    } on IOException {
      // Un dessin manque : on peut jouer quand même.
    }
    return MorceauOuvert(
      id: id,
      morceau: lu.morceau,
      dessins: dessine,
      relecture: await _relecture(id),
      photos: _fichiers(id, 'photos'),
      corrige: _fichiers(id, 'avant').isNotEmpty,
    );
  }

  List<String> _fichiers(IdMorceau id, String sousDossier) {
    final d = Directory(_chemin(id, sousDossier));
    if (!d.existsSync()) return const [];
    return [for (final f in d.listSync().whereType<File>()) f.path]..sort();
  }

  Future<Relecture> _relecture(IdMorceau id) async {
    try {
      return lireControleJson(await FichierJson(_chemin(id, _controle)).lire());
    } on FormatException {
      return const Relecture();
    }
  }

  @override
  Future<void> garderRelecture(IdMorceau id, Relecture relecture) =>
      FichierJson(_chemin(id, _controle)).ecrire(ecrireControleJson(relecture));

  @override
  Future<EchecImport?> corriger(
    IdMorceau id, {
    required int mesure,
    required List<Correction> gestes,
  }) => _atelier.corriger(_chemin(id), mesure: mesure, gestes: gestes).fin;

  @override
  Future<EchecImport?> annulerCorrection(IdMorceau id) => _atelier.annuler(_chemin(id)).fin;

  @override
  Future<FicheMorceau?> dejaLa(String fichier) async {
    final memeNom = await _fiche(IdMorceau(nomDeDossier(fichier)));
    if (memeNom != null) return memeNom;
    final empreinte = await _empreinte(fichier);
    if (empreinte == null) return null;
    for (final fiche in await lister()) {
      try {
        final origine = await FichierJson(_chemin(fiche.id, _origine)).lire();
        if (origine case {'empreinte': final String e} when e == empreinte) return fiche;
      } on FormatException {
        continue;
      }
    }
    return null;
  }

  Future<String?> _empreinte(String fichier) async {
    try {
      return '${sha256.convert(await File(fichier).readAsBytes())}';
    } on IOException {
      return null;
    }
  }

  /// Un nom de dossier simple, tiré du nom du fichier : « Für Élise.mxl » donne `fur-elise`.
  static String nomDeDossier(String fichier) {
    const avec = 'àâäãáçéèêëíìîïñóòôöõúùûüýÿ';
    const sans = 'aaaaaceeeeiiiinooooouuuuyy';
    final nom = p.basenameWithoutExtension(fichier).toLowerCase();
    final simple = nom
        .split('')
        .map((c) => avec.contains(c) ? sans[avec.indexOf(c)] : c)
        .join()
        .replaceAll(RegExp('[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return simple.isEmpty ? 'morceau' : simple;
  }

  IdMorceau _libre(String fichier) {
    final base = nomDeDossier(fichier);
    var id = IdMorceau(base);
    for (var i = 2; Directory(_chemin(id)).existsSync(); i++) {
      id = IdMorceau('$base-$i');
    }
    return id;
  }

  @override
  ImportEnCours ajouter(String fichier, {IdMorceau? remplace}) {
    final id = remplace ?? _libre(fichier);
    Directory(_racine).createSync(recursive: true);
    final travail = _atelier.importer(fichier, vers: _chemin(id), remplacer: remplace != null);
    return ImportEnCours(travail: travail, resultat: _conclure(id, fichier, travail));
  }

  @override
  ImportEnCours ajouterPhotos(List<String> photos, {required List<String> lecteur}) {
    final id = _libre('partition');
    Directory(_racine).createSync(recursive: true);
    final travail = _atelier.lirePhotos(photos, vers: _chemin(id), lecteur: lecteur);
    return ImportEnCours(travail: travail, resultat: _conclure(id, photos.first, travail));
  }

  Future<ResultatAjout> _conclure(IdMorceau id, String fichier, Travail travail) async {
    final echec = await travail.fin;
    if (echec != null) return AjoutEchoue(echec);
    final empreinte = await _empreinte(fichier);
    await FichierJson(_chemin(id, _origine))
        .ecrire({'version': 1, 'fichier': p.basename(fichier), 'empreinte': empreinte});
    final fiche = await _fiche(id);
    return fiche == null
        ? const AjoutEchoue(EchecImport(RaisonEchec.illisible))
        : MorceauAjoute(fiche);
  }

  @override
  Future<void> renommer(IdMorceau id, {required String titre, required String compositeur}) async {
    final fichier = FichierJson(_chemin(id, 'morceau.json'));
    if (await fichier.lire() case final Map<String, dynamic> contenu) {
      await fichier.ecrire({...contenu, 'titre': titre, 'compositeur': compositeur});
    }
  }

  @override
  Future<void> supprimer(IdMorceau id) async {
    final d = Directory(_chemin(id));
    if (d.existsSync()) await d.delete(recursive: true);
  }

  @override
  Future<void> installerExemples({bool encore = false}) async {
    final marque = File(p.join(_racine, '.exemples'));
    if (marque.existsSync() && !encore) return;
    for (final MapEntry(key: nom, value: exemple) in exemples.entries) {
      for (final MapEntry(key: chemin, value: octets) in (await exemple()).entries) {
        final fichier = File(_chemin(IdMorceau(nom), chemin));
        await fichier.create(recursive: true);
        await fichier.writeAsBytes(octets);
      }
    }
    await marque.create(recursive: true);
    await marque.writeAsString(jsonEncode(exemples.keys.toList()));
  }
}
