import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/fonctions/accueil/accueil_view_model.dart';
import 'package:tok_app/fonctions/import/import_view_model.dart';
import 'package:tok_app/fonctions/navigation/navigation_view_model.dart';
import 'package:tok_app/fonctions/photo/photo_view_model.dart';
import 'package:tok_app/fonctions/reglages/mise_a_jour_view_model.dart';
import 'package:tok_app/fonctions/repertoire/repertoire_view_model.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../ecrans_test.dart' show disque;
import '../repertoire_test.dart' show copieDeLOde;
import 'banc.dart';
import 'services_faux.dart';

final doute = Doute(
  genre: GenreDeDoute.rythme,
  mesure: 6,
  main: Main.droite,
  trouve: Beat(3.5),
  attendu: Beat(4),
  note: IdNote('n27'),
);

/// Un morceau au titre long, avec des photos et un doute : le cas le plus chargé.
MorceauOuvert morceauCharge() {
  final ode = copieDeLOde(
    'charge',
    'Sonate pour piano n° 14 en do dièse mineur, « Clair de lune »',
  );
  return MorceauOuvert(
    id: ode.id,
    morceau: ode.morceau,
    dessins: ode.dessins,
    relecture: Relecture([doute], const [1, 9]),
    photos: const ['/p1.jpg', '/p2.jpg'],
  );
}

Banc bancCharge(WidgetTester tester) {
  final banc = Banc(tester, morceaux: [lireOde(), morceauCharge()]);
  banc.progression
    ..disques[idOde] = disque({1: 96, 2: 94, 3: 91})
    ..dernier = const IdMorceau('charge')
    ..tempsDeJeu = const TempsDeJeu().ajouter(DateTime(2026, 12, 28), const Duration(minutes: 135));
  return banc;
}

const nouvelleVersion = NouvelleVersion(
  version: Version(9, 0, 0),
  adresse: 'https://exemple/Tok-9.0.0.exe',
  taille: 35000000,
  empreinte: '',
);

/// Chaque écran de l'app, et comment y arriver.
final Map<String, Future<void> Function(Banc)> tousLesEcrans = {
  '01 bienvenue': (b) => b.aller(const LieuAccueil()),
  '02 brancher': (b) async {
    b.prise.debrancher();
    b.conteneur.read(accueilProvider.notifier).refaire(Etape.brancher);
  },
  '03 régler': (b) async {
    b.conteneur.read(accueilProvider.notifier).refaire(Etape.grave);
    await b.jouer(36);
    await b.jouer(40);
  },
  '04 livre': (b) => b.ouvrirSansRemonter(),
  '04 livre avec un doute': (b) async {
    await b.ouvrirSansRemonter();
    await b.vm.ouvrir(const IdMorceau('charge'), passage: 2);
  },
  '05 écouter': (b) async {
    await b.ouvrirSansRemonter();
    b.vm.ecouter();
    await b.attendre(const Duration(seconds: 2), image: 100);
  },
  '06 apprendre': (b) async {
    await b.ouvrirSansRemonter(passage: 2);
    b.vm.apprendre();
    await b.jouer(61);
  },
  '06 prise': (b) async {
    await b.ouvrirSansRemonter(passage: 2);
    b.vm.prise();
    await b.attendre(const Duration(seconds: 1), image: 100);
  },
  '07 pause': (b) async {
    await b.ouvrirSansRemonter();
    b.vm
      ..apprendre()
      ..pause();
  },
  '08 débranché': (b) async {
    await b.ouvrirSansRemonter();
    b.vm.apprendre();
    b.prise.debrancher();
  },
  '09 prise ratée': (b) async {
    await b.ouvrirSansRemonter(passage: 2);
    b.vm.prise();
    await b.jouerUnePrise(garder: (rang) => rang < 4 || rang > 7);
  },
  '09 passage appris': (b) async {
    await b.ouvrirSansRemonter(passage: 2);
    b.vm.apprendre(mesure: 6);
    for (final midi in [67, 65, 64, 62]) {
      await b.jouer(midi);
    }
    await b.attendre(const Duration(seconds: 6), image: 100);
  },
  '09 prise retenue': (b) async {
    await b.ouvrirSansRemonter();
    await b.vm.ouvrir(const IdMorceau('charge'), passage: 2);
    b.vm.prise();
    await b.jouerUnePrise();
  },
  '10 prise gravée': (b) async {
    await b.ouvrirSansRemonter(passage: 2);
    b.vm.prise();
    await b.jouerUnePrise(garder: (rang) => rang > 1);
  },
  '11 tout est gravé': (b) async {
    await b.ouvrirSansRemonter(passage: 4);
    b.vm.prise();
    await b.jouerUnePrise();
  },
  '12 répertoire vide': (b) async {
    b.morceaux.fiches.clear();
    await b.conteneur.read(repertoireProvider.notifier).actualiser();
  },
  '13 répertoire': (b) async {
    b.son.etat = EtatSon.sansSortie;
    b.progression.abimes = ['/x'];
    b.miseAJour.publiee = nouvelleVersion;
    b.conteneur.invalidate(miseAJourVmProvider);
    b.conteneur.read(repertoireProvider.notifier).suivant();
    await b.conteneur.read(repertoireProvider.notifier).actualiser();
  },
  '13 renommer': (b) async {
    b.conteneur.read(repertoireProvider.notifier)
      ..suivant()
      ..renommer();
  },
  '13 supprimer': (b) async {
    b.conteneur.read(repertoireProvider.notifier)
      ..suivant()
      ..demanderASupprimer();
  },
  '14 ajouter': (b) => b.aller(const LieuImport()),
  '14 déjà là': (b) => b.conteneur.read(importProvider.notifier).proposer('/ode.mxl'),
  '15 module photo': (b) async {
    b.module.installe = false;
    b.conteneur.read(photoProvider.notifier).ouvrir();
  },
  '16 pages': (b) async {
    final photo = b.conteneur.read(photoProvider.notifier)..ouvrir();
    await photo.ajouter(['/1.jpg', '/2-sombre.jpg', '/3.jpg', '/4.jpg', '/5.jpg', '/6.jpg']);
  },
  '16 sans page': (b) async => b.conteneur.read(photoProvider.notifier).ouvrir(),
  '17 lecture': (b) async {
    _importer(b);
    await b.souffler();
    b.morceaux.travail!.avancer(3, 8);
  },
  '18 vérifier': (b) async {
    await b.ouvrirSansRemonter();
    await b.vm.ouvrir(const IdMorceau('charge'), passage: 2);
    await b.souffler();
    await b.bouton('Vérifier la mesure 6');
  },
  '18 tout est vérifié': (b) async {
    await tousLesEcrans['18 vérifier']!(b);
    await b.souffler();
    await b.etiquette('C’est bon comme ça');
  },
  '18 suivre la photo': (b) async {
    await tousLesEcrans['18 tout est vérifié']!(b);
    await b.souffler();
    await b.etiquette('Écouter en suivant la photo');
  },
  '19 corriger': (b) async {
    await tousLesEcrans['18 vérifier']!(b);
    await b.souffler();
    await b.etiquette('Corriger');
  },
  '20 prêt': (b) async {
    _importer(b);
    await b.souffler();
    b.morceaux.travail!.finir();
  },
  '20 prêt, avec des doutes': (b) async {
    b.morceaux.relectureDesPhotos = Relecture([doute]);
    _photo(b);
    await b.souffler();
    b.morceaux.travail!.finir();
  },
  '21 photo illisible': (b) async {
    _photo(b);
    await b.souffler();
    b.morceaux.travail!.finir(RaisonEchec.photoIllisible);
  },
  '21 fichier raté': (b) async {
    _importer(b);
    await b.souffler();
    b.morceaux.travail!.finir(RaisonEchec.illisible);
  },
  '22 progrès': (b) => b.aller(const LieuProgres()),
  for (final page in PageDeReglages.values)
    '${23 + page.index} réglages, ${page.titre}': (b) => b.aller(LieuReglages(page)),
  '26 nouvelle version': (b) async {
    b.miseAJour.publiee = nouvelleVersion;
    b.conteneur.invalidate(miseAJourVmProvider);
    await b.aller(const LieuReglages(PageDeReglages.aPropos));
    await b.souffler();
    await b.bouton('Mettre à jour');
    b.miseAJour.finir(EchecTelechargement.disque);
  },
  '26 licences': (b) => b.aller(const LieuLicences()),
};

void _importer(Banc b) => b.conteneur.read(importProvider.notifier).proposer('/valse.mxl');
void _photo(Banc b) => b.conteneur.read(importProvider.notifier).lirePhotos(['/1.jpg']);

/// Ouvre un écran et le laisse se poser.
Future<Banc> ouvrirEcran(
  WidgetTester tester,
  String nom, {
  Size fenetre = const Size(1440, 900),
  double texte = 1,
}) async {
  tester.platformDispatcher.textScaleFactorTestValue = texte;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final banc = bancCharge(tester);
  await banc.monter(fenetre: fenetre);
  await banc.souffler();
  await tousLesEcrans[nom]!(banc);
  await banc.souffler();
  // Les animations finissent ; un jeu en cours, lui, continue.
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  return banc;
}
