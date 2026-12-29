import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/fonctions/morceau/morceau_etat.dart';
import 'package:tok_app/fonctions/services.dart';
import 'package:tok_domaine/tok_domaine.dart';
import 'package:tok_infra/tok_infra.dart';

import 'soutien/banc.dart';

/// L'app avec les vrais dépôts et le vrai atelier. Seuls le temps, le clavier et le son sont faux.
class BancReel extends Banc {
  BancReel(super.tester, this._donnees, Reglages lus) : super(reglages: lus);

  final String _donnees;

  /// Relit le disque, comme un vrai lancement.
  static Future<BancReel> lancer(WidgetTester tester, String donnees) async {
    final lus = await tester.runAsync(DepotReglagesFichier('$donnees/reglages.json').lire);
    final banc = BancReel(tester, donnees, lus!);
    await banc.monter();
    return banc;
  }

  @override
  List<Override> get depots => [
    depotReglagesProvider.overrideWithValue(DepotReglagesFichier('$_donnees/reglages.json')),
    reglagesDeDepartProvider.overrideWithValue(reglages),
    depotMorceauxProvider.overrideWithValue(
      DepotMorceauxDossier(
        _donnees,
        AtelierProcessus([
          Platform.isWindows ? 'python' : 'python3',
          '-m',
          'atelier',
        ], dossierDeTravail: '../atelier'),
      ),
    ),
    depotProgressionProvider.overrideWithValue(DepotProgressionFichier(_donnees)),
  ];

  /// Laisse travailler le disque et l'atelier jusqu'à voir [texte].
  Future<void> jusqua(String texte) async {
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      if (find.textContaining(texte).evaluate().isNotEmpty) return;
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    fail('« $texte » ne s’est jamais affiché');
  }

  Future<void> fermer() async {
    // Les dernières écritures finissent, puis l'app disparaît.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpWidget(const SizedBox());
  }
}

void main() {
  testWidgets('FIN-01 du premier lancement à la progression retrouvée après un redémarrage', (
    tester,
  ) async {
    final tmp = Directory.systemTemp.createTempSync('tok');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final donnees = '${tmp.path}/donnees';
    final fichier = File('${tmp.path}/Ma partition.musicxml')
      ..writeAsBytesSync(File('../morceaux/ode-a-la-joie/source.musicxml').readAsBytesSync());

    // Le premier lancement : bienvenue, brancher, régler.
    var banc = await BancReel.lancer(tester, donnees);
    expect(find.text('Apprends un vrai morceau.'), findsOneWidget);
    await banc.etiquette('Commencer');
    await banc.etiquette('C’est branché');
    await banc.jouer(36);
    await banc.jouer(96);
    await banc.jusqua('Silence radio.');

    // Importer un morceau.
    await banc.etiquette('Ajouter un morceau');
    banc.selecteur.reponse = fichier.path;
    await banc.etiquette('Choisir un fichier');
    await banc.jusqua('C’est prêt.');
    await tester.enterText(find.byType(EditableText).first, 'Hymne');
    await banc.etiquette('Jouer le passage 1');
    await banc.jusqua('À graver');

    // Le jouer et le graver.
    await banc.etiquette('Prise');
    await banc.jouerUnePrise(garder: (rang) => rang != 4);
    expect(banc.pose.phase, isA<PriseGravee>());
    expect(find.text('93 %'), findsOneWidget);
    await banc.fermer();

    // Redémarrer : pas de bienvenue, le morceau et la prise sont là.
    banc = await BancReel.lancer(tester, donnees);
    await banc.jusqua('Hymne');
    expect(find.textContaining('1 passage sur 4'), findsOneWidget);
    await banc.bouton('Progrès');
    await banc.jusqua('1 passage gravé');
    expect(find.textContaining('meilleure prise 93 %'), findsOneWidget);
    await banc.etiquette('Reprendre « Hymne »');
    await banc.jusqua('Passage 2');
    expect(banc.pose.pupitre.disque.prise(1)!.intensites, hasLength(15));
    await banc.fermer();
  });
}
