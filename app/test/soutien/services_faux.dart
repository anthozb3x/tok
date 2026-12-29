import 'dart:async';
import 'dart:io';

import 'package:tok_domaine/tok_domaine.dart';
import 'package:tok_infra/tok_infra.dart';

class HorlogeFausse implements Horloge {
  @override
  Duration maintenant = const Duration(hours: 1);
}

class CalendrierFaux implements Calendrier {
  @override
  DateTime aujourdhui = DateTime(2026, 12, 29, 18);
}

/// Le clavier et la souris des tests : on joue en appelant [jouer].
class SourceFausse implements SourceNotes {
  SourceFausse(this._horloge);
  final Horloge _horloge;
  final _gestes = StreamController<Geste>.broadcast(sync: true);

  @override
  Stream<Geste> get gestes => _gestes.stream;

  void enfoncer(int midi, [Force force = Force.moyenne]) =>
      _gestes.add(NoteJouee(_horloge.maintenant, Hauteur(midi), force, enfoncee: true));
  void relacher(int midi) => _gestes.add(NoteJouee.relachee(_horloge.maintenant, Hauteur(midi)));
}

class ClavierDuPcFaux implements SourceCoupable {
  @override
  bool actif = true;
  @override
  Stream<Geste> get gestes => const Stream.empty();
}

class PriseFausse implements PriseMidi {
  final _evenements = StreamController<EvenementMateriel>.broadcast(sync: true);
  @override
  List<ClavierMidi> claviers = const [ClavierMidi('a', 'Clavier A')];
  @override
  ClavierMidi? actif = const ClavierMidi('a', 'Clavier A');

  @override
  Stream<EvenementMateriel> get evenements => _evenements.stream;
  @override
  Stream<Geste> get gestes => const Stream.empty();

  void debrancher() {
    final parti = actif!;
    actif = null;
    claviers = const [];
    _evenements.add(ClavierDebranche(parti));
  }

  void brancher([ClavierMidi clavier = const ClavierMidi('a', 'Clavier A')]) {
    actif = clavier;
    claviers = [clavier];
    _evenements.add(ClavierBranche(clavier));
  }

  @override
  Future<void> ouvrir({String? prefere}) async {}
  @override
  Future<void> choisir(ClavierMidi clavier) async => actif = clavier;
  @override
  Future<void> fermer() async {}
}

class SonFaux implements SortieSon {
  final joues = <(int, double)>[];
  final clics = <bool>[];
  double? volume;
  String? sortie;
  EtatSon etat = EtatSon.pret;

  @override
  Voix? jouer(Hauteur hauteur, Force force) {
    joues.add((hauteur.midi, force.valeur));
    return Voix(joues.length);
  }

  @override
  void battre({required bool premier}) => clics.add(premier);
  @override
  void relacher(Voix voix) {}
  @override
  void regler(double volume) => this.volume = volume;
  @override
  Duration get tampon => const Duration(milliseconds: 6);
  @override
  List<String> get sorties => const ['Haut-parleurs', 'Casque'];
  @override
  Future<void> choisirSortie(String? nom) async => sortie = nom;
  @override
  Future<EtatSon> preparer() async => etat;
  @override
  Future<void> fermer() async {}
}

class ReglagesEnMemoire implements DepotReglages {
  Reglages gardes = const Reglages();
  @override
  Future<Reglages> lire() async => gardes;
  @override
  Future<void> garder(Reglages reglages) async => gardes = reglages;
}

class ProgressionEnMemoire implements DepotProgression {
  final disques = <IdMorceau, Disque>{};
  TempsDeJeu tempsDeJeu = const TempsDeJeu();
  IdMorceau? dernier;

  @override
  List<String> abimes = [];
  @override
  Future<Disque> lire(IdMorceau id, {required int passages}) async =>
      disques[id]?.avecPassages(passages) ?? Disque(passages);
  @override
  Future<void> garder(IdMorceau id, Disque disque) async => disques[id] = disque;
  @override
  Future<void> oublier(IdMorceau id) async => disques.remove(id);
  @override
  Future<TempsDeJeu> temps() async => tempsDeJeu;
  @override
  Future<void> ajouterTemps(DateTime date, Duration duree) async =>
      tempsDeJeu = tempsDeJeu.ajouter(date, duree);
  @override
  Future<IdMorceau?> dernierMorceau() async => dernier;
  @override
  Future<void> retenirDernier(IdMorceau id) async => dernier = id;
}

const idOde = IdMorceau('ode-a-la-joie');

/// L'Ode à la joie livrée avec l'app.
MorceauOuvert lireOde({bool dessins = true}) {
  const dossier = 'assets/morceaux/ode-a-la-joie';
  List<String> lire(String genre) => [
    for (var i = 1; i <= 4; i++) File('$dossier/$genre/0$i.svg').readAsStringSync(),
  ];
  return MorceauOuvert(
    id: idOde,
    morceau: lireMorceauJson(File('$dossier/morceau.json').readAsStringSync()).morceau,
    dessins: dessins
        ? DessinsDuMorceau(rubans: lire('ruban'), pages: lire('passages'))
        : const DessinsDuMorceau(),
  );
}

FicheMorceau ficheDe(MorceauOuvert o) => FicheMorceau(
  id: o.id,
  titre: o.morceau.titre,
  compositeur: o.morceau.compositeur,
  mesures: o.morceau.mesures.length,
  passages: o.morceau.passages.length,
  mains: o.morceau.mains.length,
  doutes: o.relecture.aVerifier.length,
  surPapier: o.photos.isNotEmpty,
);

class TravailFaux implements Travail {
  final _avancement = StreamController<Avancement>.broadcast(sync: true);
  final _fin = Completer<EchecImport?>();

  void avancer(int fait, int total, {String etape = 'dessin'}) =>
      _avancement.add((etape: etape, fait: fait, total: total));
  void finir([RaisonEchec? raison]) => _fin.complete(raison == null ? null : EchecImport(raison));

  @override
  Stream<Avancement> get avancement => _avancement.stream;
  @override
  Future<EchecImport?> get fin => _fin.future;
  @override
  void annuler() => finir(RaisonEchec.annule);
}

class ModuleFaux extends TelechargementFaux implements ModulePhoto {
  @override
  bool installe = true;
  @override
  bool publie = true;
  @override
  int get taille => 355 * 1000 * 1000;
  @override
  List<String> get commande => const ['lecteur'];

  int demandes = 0;

  @override
  Telechargement telecharger() {
    demandes++;
    return recommencer();
  }

  @override
  void finir([EchecTelechargement? echec]) {
    installe = echec == null;
    super.finir(echec);
  }
}

/// Une release prête à l'emploi. Rien ne sort de la mémoire.
class MiseAJourFausse extends TelechargementFaux implements MiseAJour {
  NouvelleVersion? publiee;
  bool ouvreLInstalleur = true;
  int recherches = 0;
  int demandes = 0;
  final installees = <Version>[];

  @override
  Future<NouvelleVersion?> chercher() async {
    recherches++;
    return publiee;
  }

  @override
  Telechargement telecharger(NouvelleVersion nouvelle) {
    demandes++;
    return recommencer();
  }

  @override
  Future<bool> installer(NouvelleVersion nouvelle) async {
    installees.add(nouvelle.version);
    return ouvreLInstalleur;
  }
}

/// Un téléchargement que le test fait avancer et finir.
class TelechargementFaux implements Telechargement {
  final _avancee = StreamController<double>.broadcast(sync: true);
  Completer<EchecTelechargement?> _fin = Completer();

  Telechargement recommencer() {
    _fin = Completer();
    return this;
  }

  void avancer(double part) => _avancee.add(part);
  void finir([EchecTelechargement? echec]) => _fin.complete(echec);

  @override
  Stream<double> get avancee => _avancee.stream;
  @override
  Future<EchecTelechargement?> get fin => _fin.future;
  @override
  void annuler() => finir(EchecTelechargement.annule);
}

/// Une photo est bonne, sauf si son nom dit le contraire.
class ExaminateurFaux implements ExaminateurDePhotos {
  @override
  Future<ExamenDePhoto?> examiner(String chemin) async => chemin.contains('abimee')
      ? null
      : ExamenDePhoto(
          petitCote: chemin.contains('petite') ? 300 : 2000,
          clarte: chemin.contains('sombre') ? 0.2 : 0.9,
          nettete: chemin.contains('floue') ? 0.05 : 0.8,
        );
}

class SelecteurFaux implements SelecteurDeFichiers {
  String? reponse;
  List<String> extensions = const [];
  @override
  Future<String?> choisir({required String quoi, required List<String> extensions}) async {
    this.extensions = extensions;
    return reponse;
  }
}

class OuvreurFaux implements Ouvreur {
  final ouverts = <String>[];
  @override
  Future<void> dossier(String chemin) async => ouverts.add(chemin);
  @override
  Future<void> adresse(String url) async => ouverts.add(url);
}

class MorceauxEnMemoire implements DepotMorceaux {
  MorceauxEnMemoire(Iterable<MorceauOuvert> morceaux)
    : ouverts = {for (final m in morceaux) m.id: m};

  final Map<IdMorceau, MorceauOuvert> ouverts;
  late final fiches = {for (final m in ouverts.values) m.id: ficheDe(m)};

  @override
  String get dossier => '/donnees';
  @override
  Future<List<FicheMorceau>> lister() async => fiches.values.toList();
  @override
  Future<MorceauOuvert?> ouvrir(IdMorceau id) async => ouverts[id];
  @override
  Future<FicheMorceau?> dejaLa(String fichier) async =>
      fichier.contains('ode') ? fiches[idOde] : null;

  /// L'import en cours : le test décide de son avancement et de sa fin.
  TravailFaux? travail;
  String? remplace;

  List<String> photosLues = const [];
  Relecture relectureDesPhotos = const Relecture();

  @override
  ImportEnCours ajouterPhotos(List<String> photos, {required List<String> lecteur}) {
    photosLues = photos;
    final t = travail = TravailFaux();
    return ImportEnCours(
      travail: t,
      resultat: t.fin.then<ResultatAjout>((echec) {
        if (echec != null) return AjoutEchoue(echec);
        final ode = lireOde();
        const id = IdMorceau('partition');
        ouverts[id] = MorceauOuvert(
          id: id,
          morceau: ode.morceau,
          dessins: ode.dessins,
          relecture: relectureDesPhotos,
          photos: photos,
        );
        return MorceauAjoute(fiches[id] = ficheDe(ouverts[id]!));
      }),
    );
  }

  @override
  ImportEnCours ajouter(String fichier, {IdMorceau? remplace}) {
    final t = travail = TravailFaux();
    this.remplace = remplace?.valeur;
    return ImportEnCours(
      travail: t,
      resultat: t.fin.then<ResultatAjout>((echec) {
        if (echec != null) return AjoutEchoue(echec);
        final id = remplace ?? const IdMorceau('valse');
        final ode = lireOde();
        ouverts[id] = MorceauOuvert(id: id, morceau: ode.morceau, dessins: ode.dessins);
        return MorceauAjoute(fiches[id] = ficheDe(ouverts[id]!));
      }),
    );
  }

  @override
  Future<void> renommer(IdMorceau id, {required String titre, required String compositeur}) async {
    final f = fiches[id]!;
    fiches[id] = FicheMorceau(
      id: id,
      titre: titre,
      compositeur: compositeur,
      mesures: f.mesures,
      passages: f.passages,
      mains: f.mains,
    );
  }

  @override
  Future<void> supprimer(IdMorceau id) async => fiches.remove(id);
  final corrections = <(int, List<Correction>)>[];
  EchecImport? echecDeCorrection;

  @override
  Future<void> garderRelecture(IdMorceau id, Relecture relecture) async =>
      ouverts[id] = ouverts[id]!.avecRelecture(relecture);
  @override
  Future<EchecImport?> corriger(
    IdMorceau id, {
    required int mesure,
    required List<Correction> gestes,
  }) async {
    if (echecDeCorrection != null) return echecDeCorrection;
    corrections.add((mesure, gestes));
    final o = ouverts[id]!;
    ouverts[id] = o.avecRelecture(
      Relecture([
        for (final d in o.relecture.doutes) d.mesure == mesure ? d.avec(StatutDeDoute.corrigee) : d,
      ]),
    );
    return null;
  }

  @override
  Future<EchecImport?> annulerCorrection(IdMorceau id) async {
    corrections.removeLast();
    return null;
  }

  @override
  Future<void> installerExemples({bool encore = false}) async {
    if (encore) ouverts[idOde] = lireOde();
    if (encore) fiches[idOde] = ficheDe(ouverts[idOde]!);
  }
}
