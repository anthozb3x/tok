import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:tok_application/tok_application.dart';
import 'package:tok_domaine/tok_domaine.dart';
import 'package:tok_infra/tok_infra.dart';

import '../cadre/ambiance_du_joueur.dart';
import '../fonctions/services.dart';
import '../version.dart';

/// Relie chaque interface à sa vraie implémentation. C'est le seul endroit qui les connaît toutes.
Future<List<Override>> composer({String? dossier}) async {
  final donnees = dossier ?? (await getApplicationSupportDirectory()).path;
  final horloge = HorlogeSysteme();

  final depotReglages = DepotReglagesFichier(p.join(donnees, 'reglages.json'));
  final reglages = await depotReglages.lire();

  final midi = PriseMidiUsb(horloge);
  final pc = ClavierDuPc(horloge)..actif = reglages.clavierDuPc;
  final ecran = ClavierDeLEcran(horloge);
  final source = SourcesReunies([midi, pc, ecran]);

  final son = Piano();
  final instrument = Instrument(son)..sonDuJoueur = reglages.sonDeTok;
  // Branché avant tout le reste : le son part en premier.
  EcouterLeJoueur(source, instrument);

  final morceaux = DepotMorceauxDossier(
    donnees,
    _atelier(),
    exemples: const {'ode-a-la-joie': _lireOde},
  );
  await morceaux.installerExemples();

  // L'écran s'ouvre sans attendre les sons ni les claviers.
  pc.ouvrir();
  unawaited(midi.ouvrir(prefere: reglages.clavier));
  final preparation = _preparerLeSon(son, reglages);

  return [
    horlogeProvider.overrideWithValue(horloge),
    calendrierProvider.overrideWithValue(const _CalendrierSysteme()),
    sourceNotesProvider.overrideWithValue(source),
    priseMidiProvider.overrideWithValue(midi),
    sortieSonProvider.overrideWithValue(son),
    instrumentProvider.overrideWithValue(instrument),
    clavierDuPcProvider.overrideWithValue(pc),
    preparationDuSonProvider.overrideWith((_) => preparation),
    depotReglagesProvider.overrideWithValue(depotReglages),
    reglagesDeDepartProvider.overrideWithValue(reglages),
    depotMorceauxProvider.overrideWithValue(morceaux),
    selecteurProvider.overrideWithValue(const SelecteurDuSysteme()),
    examinateurProvider.overrideWithValue(const ExaminateurUi()),
    modulePhotoProvider.overrideWithValue(
      ModulePhotoTelecharge(
        donnees,
        await rootBundle.loadString('assets/module_photo.json'),
        // Pour essayer un module avant de le publier.
        adresse: Platform.environment['TOK_MODULE_PHOTO'],
      ),
    ),
    miseAJourProvider.overrideWithValue(
      Platform.isWindows ? MiseAJourGithub(donnees, Version.lire(versionDeTok)!) : null,
    ),
    ouvreurProvider.overrideWithValue(const OuvreurDuSysteme()),
    depotProgressionProvider.overrideWithValue(DepotProgressionFichier(donnees)),
    sourisProvider.overrideWithValue((enfoncer: ecran.enfoncer, relacher: ecran.relacher)),
  ];
}

Future<EtatSon> _preparerLeSon(SortieSon son, Reglages reglages) async {
  final etat = await son.preparer();
  son.regler(reglages.volume);
  if (reglages.sortie != null) await son.choisirSortie(reglages.sortie);
  return etat;
}

/// L'atelier livré à côté de l'app, ou celui du dépôt pendant le développement.
AtelierProcessus _atelier() {
  final executable = Platform.isWindows ? 'atelier.exe' : 'atelier';
  final livre = p.join(p.dirname(Platform.resolvedExecutable), 'atelier', executable);
  if (File(livre).existsSync()) return AtelierProcessus([livre]);
  final python = Platform.isWindows ? 'python' : 'python3';
  return AtelierProcessus([python, '-m', 'atelier'], dossierDeTravail: _atelierDuDepot());
}

String? _atelierDuDepot() {
  var ici = Directory(p.dirname(Platform.resolvedExecutable));
  while (ici.path != ici.parent.path) {
    final candidat = p.join(ici.path, 'atelier');
    if (File(p.join(candidat, 'atelier', '__main__.py')).existsSync()) return candidat;
    ici = ici.parent;
  }
  return null;
}

Future<Map<String, List<int>>> _lireOde() async {
  const racine = 'assets/morceaux/ode-a-la-joie';
  final manifeste = await AssetManifest.loadFromAssetBundle(rootBundle);
  return {
    for (final cle in manifeste.listAssets().where((a) => a.startsWith('$racine/')))
      cle.substring(racine.length + 1): Uint8List.sublistView(await rootBundle.load(cle)),
  };
}

class _CalendrierSysteme implements Calendrier {
  const _CalendrierSysteme();
  @override
  DateTime get aujourdhui => DateTime.now();
}
