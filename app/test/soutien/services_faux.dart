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
);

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
  Future<FicheMorceau?> dejaLa(String fichier) async => null;
  @override
  ImportEnCours ajouter(String fichier, {IdMorceau? remplace}) => throw UnimplementedError();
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
  @override
  Future<void> installerExemples() async {}
}
