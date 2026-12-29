import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/features/piece/piece_state.dart';
import 'package:tok_app/features/services.dart';
import 'package:tok_domain/tok_domain.dart';
import 'package:tok_infra/tok_infra.dart';

import 'support/bench.dart';

/// L'app avec les vrais dépôts et le vrai atelier. Seuls le temps, le clavier et le son sont faux.
class RealBench extends Bench {
  RealBench(super.tester, this._data, Settings read) : super(settings: read);

  final String _data;

  /// Relit le disque, comme un vrai lancement.
  static Future<RealBench> launch(WidgetTester tester, String data) async {
    final read = await tester.runAsync(FileSettingsRepository('$data/reglages.json').read);
    final bench = RealBench(tester, data, read!);
    await bench.mount();
    return bench;
  }

  @override
  List<Override> get repositories => [
    settingsRepositoryProvider.overrideWithValue(FileSettingsRepository('$_data/reglages.json')),
    startSettingsProvider.overrideWithValue(settings),
    pieceRepositoryProvider.overrideWithValue(
      FolderPieceRepository(
        _data,
        AtelierProcess([
          Platform.isWindows ? 'python' : 'python3',
          '-m',
          'atelier',
        ], workingFolder: '../atelier'),
      ),
    ),
    progressRepositoryProvider.overrideWithValue(FileProgressRepository(_data)),
  ];

  /// Laisse travailler le disque et l'atelier jusqu'à voir [texte].
  Future<void> waitFor(String text) async {
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      if (find.textContaining(text).evaluate().isNotEmpty) return;
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    fail('« $text » ne s’est jamais affiché');
  }

  Future<void> close() async {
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
    final data = '${tmp.path}/donnees';
    final file = File('${tmp.path}/Ma partition.musicxml')
      ..writeAsBytesSync(File('../morceaux/ode-a-la-joie/source.musicxml').readAsBytesSync());

    // Le premier lancement : bienvenue, brancher, régler.
    var bench = await RealBench.launch(tester, data);
    expect(find.text('Apprends un vrai morceau.'), findsOneWidget);
    await bench.label('Commencer');
    await bench.label('C’est branché');
    await bench.play(36);
    await bench.play(96);
    await bench.waitFor('Silence radio.');

    // Importer un morceau.
    await bench.label('Ajouter un morceau');
    bench.picker.response = file.path;
    await bench.label('Choisir un fichier');
    await bench.waitFor('C’est prêt.');
    await tester.enterText(find.byType(EditableText).first, 'Hymne');
    await bench.label('Jouer le passage 1');
    await bench.waitFor('À graver');

    // Le jouer et le graver.
    await bench.label('Prise');
    await bench.playUnhurried(mistakes: {4});
    expect(bench.loaded.phase, isA<EngravedTake>());
    expect(find.text('93 %'), findsOneWidget);
    await bench.close();

    // Redémarrer : pas de bienvenue, le morceau et la prise sont là.
    bench = await RealBench.launch(tester, data);
    await bench.waitFor('Hymne');
    expect(find.textContaining('1 passage sur 4'), findsOneWidget);
    await bench.button('Progrès');
    await bench.waitFor('1 passage gravé');
    expect(find.textContaining('meilleure prise 93 %'), findsOneWidget);
    await bench.label('Reprendre « Hymne »');
    await bench.waitFor('Passage 2');
    expect(bench.loaded.desk.disc.take(1)!.velocities, hasLength(15));
    await bench.close();
  });
}
