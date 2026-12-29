import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/app_tok.dart';
import 'package:tok_app/cadre/ambiance_du_joueur.dart';
import 'package:tok_app/fonctions/morceau/morceau_etat.dart';
import 'package:tok_app/fonctions/morceau/morceau_view_model.dart';
import 'package:tok_app/fonctions/navigation/navigation_view_model.dart';
import 'package:tok_app/fonctions/reglages/reglages_view_model.dart';
import 'package:tok_app/fonctions/services.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Sillon;

import 'services_faux.dart';

/// Toute l'app, avec un faux clavier, un faux son et une horloge qu'on avance à la main.
class Banc {
  Banc(
    this.tester, {
    List<MorceauOuvert>? morceaux,
    this.reglages = const Reglages(accueilVu: true, priseAuTempo: true),
  }) : morceaux = MorceauxEnMemoire(morceaux ?? [lireOde()]);

  final WidgetTester tester;
  final Reglages reglages;
  final MorceauxEnMemoire morceaux;
  final horloge = HorlogeFausse();
  final calendrier = CalendrierFaux();
  final prise = PriseFausse();
  final son = SonFaux();
  final progression = ProgressionEnMemoire();
  final depotReglages = ReglagesEnMemoire();
  final selecteur = SelecteurFaux();
  final clavierDuPc = ClavierDuPcFaux();
  final module = ModuleFaux();
  final miseAJour = MiseAJourFausse();
  final ouvreur = OuvreurFaux();
  late final source = SourceFausse(horloge);
  late ProviderContainer conteneur;

  /// Ce qui se garde d'une fois à l'autre. En mémoire ici, sur le disque dans le bout en bout.
  List<Override> get depots => [
    depotReglagesProvider.overrideWithValue(depotReglages),
    reglagesDeDepartProvider.overrideWithValue(reglages),
    depotMorceauxProvider.overrideWithValue(morceaux),
    depotProgressionProvider.overrideWithValue(progression),
  ];

  List<Override> get services => [
    horlogeProvider.overrideWithValue(horloge),
    calendrierProvider.overrideWithValue(calendrier),
    sourceNotesProvider.overrideWithValue(source),
    priseMidiProvider.overrideWithValue(prise),
    sortieSonProvider.overrideWithValue(son),
    ...depots,
    selecteurProvider.overrideWithValue(selecteur),
    clavierDuPcProvider.overrideWithValue(clavierDuPc),
    miseAJourProvider.overrideWithValue(miseAJour),
    modulePhotoProvider.overrideWithValue(module),
    examinateurProvider.overrideWithValue(ExaminateurFaux()),
    preparationDuSonProvider.overrideWith((_) => son.preparer()),
    ouvreurProvider.overrideWithValue(ouvreur),
    sourisProvider.overrideWithValue((enfoncer: source.enfoncer, relacher: source.relacher)),
  ];

  Future<void> monter({Size fenetre = const Size(1440, 900)}) async {
    tester.view
      ..physicalSize = fenetre
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    conteneur = ProviderContainer(overrides: services);
    addTearDown(conteneur.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(container: conteneur, child: const AppTok()));
    await tester.pump();
  }

  Future<void> ouvrirOde({int? passage}) async {
    await monter();
    await ouvrirSansRemonter(passage: passage);
  }

  Future<void> ouvrirSansRemonter({int? passage}) async {
    conteneur.read(navigationProvider.notifier).aller(const LieuMorceau());
    await vm.ouvrir(idOde, passage: passage);
    await tester.pump();
  }

  /// Change les réglages sans relancer l'app.
  Future<void> regler(Reglages reglages) async {
    conteneur.read(reglagesProvider.notifier).changer((_) => reglages);
    await tester.pump();
  }

  /// Laisse finir ce qui attend un disque ou un outil, sans faire avancer l'heure.
  Future<void> souffler() async {
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
  }

  Future<void> aller(Lieu lieu) async {
    conteneur.read(navigationProvider.notifier).aller(lieu);
    await souffler();
  }

  MorceauViewModel get vm => conteneur.read(morceauProvider.notifier);
  MorceauPose get pose => conteneur.read(morceauProvider) as MorceauPose;

  /// Laisse passer du temps, image par image.
  Future<void> attendre(Duration duree, {int image = 16}) async {
    for (var reste = duree.inMilliseconds; reste > 0; reste -= image) {
      final pas = Duration(milliseconds: reste < image ? reste : image);
      horloge.maintenant += pas;
      await tester.pump(pas);
    }
  }

  /// Une touche brève, un instant plus tard.
  Future<void> jouer(int midi, [Force force = Force.moyenne]) async {
    await attendre(const Duration(milliseconds: 4));
    source.enfoncer(midi, force);
    await tester.pump();
    source.relacher(midi);
  }

  Future<void> etiquette(String texte) async {
    await tester.tap(find.widgetWithText(Etiquette, texte));
    await tester.pump();
  }

  Future<void> bouton(String texte) async {
    await tester.tap(find.widgetWithText(BoutonTok, texte));
    await tester.pump();
  }

  Future<void> touche(LogicalKeyboardKey touche) async {
    await tester.sendKeyEvent(touche);
    await tester.pump();
  }

  /// Joue une prise qui attend. [fautes] : les notes cherchées à côté avant d'être trouvées.
  Future<void> jouerEnPrenantSonTemps({Set<int> fautes = const {}}) async {
    final notes = pose.morceau
        .notesDe(pose.passage)
        .where((n) => pose.mains.comprend(n.main))
        .toList();
    for (final (rang, note) in notes.indexed) {
      await attendre(const Duration(milliseconds: 1500), image: 100);
      if (fautes.contains(rang)) await jouer(note.hauteur.midi + 1);
      await jouer(note.hauteur.midi);
    }
    await attendre(const Duration(seconds: 6), image: 100);
  }

  /// Joue une prise au tempo du passage ouvert. [garder] choisit les notes jouées.
  Future<void> jouerUnePrise({bool Function(int rang)? garder}) async {
    final tempo = pose.vitesse.de(pose.morceau.tempo);
    final depart = horloge.maintenant;
    final notes = pose.morceau
        .notesDe(pose.passage)
        .where((n) => pose.mains.comprend(n.main))
        .toList();
    for (final (rang, note) in notes.indexed) {
      final heure = depart + tempo.duree(Beat(4) + (note.debut - pose.passage.debut));
      await attendre(heure - horloge.maintenant, image: 100);
      if (!(garder?.call(rang) ?? true)) continue;
      source.enfoncer(note.hauteur.midi);
      await tester.pump();
      source.relacher(note.hauteur.midi);
    }
    await attendre(tempo.duree(Beat(3)), image: 100);
  }

  /// Compare l'écran à son image, sous Linux seulement comme dans tok_design.
  Future<void> comparer(String nom) async {
    if (Platform.isLinux) {
      await expectLater(find.byType(AppTok), matchesGoldenFile('images/$nom.png'));
    } else {
      expect(find.byType(AppTok), findsOneWidget);
    }
  }
}

Finder interrupteur(String nom) => find.byWidgetPredicate((w) => w is Interrupteur && w.nom == nom);
