import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tok_app/features/navigation/navigation_view_model.dart';
import 'package:tok_design/translation.dart';
import 'package:tok_domain/tok_domain.dart';

import 'support/bench.dart';
import 'support/all_screens.dart' show newVersion;

const _notices = 'Une nouvelle version est là';

Future<Bench> _repertoire(WidgetTester tester, {bool search = true, bool published = true}) async {
  final bench = Bench(tester, settings: Settings(welcomeSeen: true, checkForUpdates: search));
  if (published) bench.updater.published = newVersion;
  await bench.mount();
  await bench.go(const RepertoireLocation());
  await bench.settle();
  return bench;
}

void main() {
  testWidgets('MAJ-02 the notice is in the repertoire and leads to the button', (tester) async {
    final bench = await _repertoire(tester);
    expect(bench.updater.requests, 0);
    await bench.button(_notices);
    expect(find.text('Version 9.0.0'), findsOneWidget);
    expect(bench.updater.requests, 0);
  });

  testWidgets('MAJ-02 without anything new, no notice', (tester) async {
    final bench = await _repertoire(tester, published: false);
    expect(bench.updater.searches, 1);
    expect(find.text(_notices), findsNothing);
  });

  testWidgets('MAJ-03 download, cancel, fail, then install', (tester) async {
    final bench = await _repertoire(tester);
    await bench.button(_notices);
    await bench.button('Mettre à jour');
    bench.updater.advance(0.42);
    await tester.pump();
    expect(find.textContaining('42 %'), findsOneWidget);

    await bench.button('Annuler');
    await bench.settle();
    expect(bench.updater.installed, isEmpty);

    await bench.button('Mettre à jour');
    bench.updater.finish(DownloadFailure.network);
    await bench.settle();
    expect(find.text(tr(DownloadFailure.network.message)), findsOneWidget);
    expect(bench.updater.installed, isEmpty);

    await bench.button('Mettre à jour');
    bench.updater.finish();
    await bench.settle();
    expect(bench.updater.installed, [const Version(9, 0, 0)]);
  });

  testWidgets('MAJ-05 if Windows blocks the installer, Tok says so and stays open', (tester) async {
    final bench = await _repertoire(tester);
    bench.updater.installerOpens = false;
    await bench.button(_notices);
    await bench.button('Mettre à jour');
    bench.updater.finish();
    await bench.settle();
    expect(find.textContaining('Windows a bloqué'), findsOneWidget);
    expect(find.text('Mettre à jour'), findsOneWidget);
  });

  testWidgets('MAJ-06 with the setting off, Tok asks nothing; back on, it searches', (
    tester,
  ) async {
    final bench = await _repertoire(tester, search: false);
    expect(bench.updater.searches, 0);
    await bench.go(const SettingsLocation(SettingsPage.about));
    await tester.tap(toggle('Mises à jour'));
    await bench.settle();
    expect(bench.updater.searches, 1);
    expect(find.text('Version 9.0.0'), findsOneWidget);
  });

  testWidgets('MAJ-06 turning the setting off also stops a download', (tester) async {
    final bench = await _repertoire(tester);
    await bench.button(_notices);
    await bench.button('Mettre à jour');
    await tester.tap(toggle('Mises à jour'));
    await bench.settle();
    expect(find.text('Version 9.0.0'), findsNothing);
    expect(bench.updater.installed, isEmpty);
  });

  test('MAJ-07 publishing takes a human, main and passing tests', () {
    final ci = File('../.github/workflows/ci.yml').readAsStringSync();
    final job = ci.split('\n  publish:').last;
    expect(job, contains('needs: [verify, windows]'));
    expect(job, contains("github.event_name == 'workflow_dispatch'"));
    expect(job, contains("github.ref == 'refs/heads/main'"));
  });
}
