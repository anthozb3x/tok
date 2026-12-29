import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_design/tok_design.dart';

/// Les tests n'affichent que des carrés tant que les vraies polices ne sont pas chargées.
Future<void> chargerPolices() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const polices = {
    'Bricolage Grotesque': 'BricolageGrotesque',
    'Onest': 'Onest',
    'Leipzig': 'Leipzig',
  };
  for (final MapEntry(key: famille, value: fichier) in polices.entries) {
    final octets = rootBundle.load('packages/tok_design/fonts/$fichier.ttf');
    await (FontLoader('packages/tok_design/$famille')..addFont(octets)).load();
  }
}

void regler(WidgetTester tester, Size fenetre) {
  tester.view
    ..physicalSize = fenetre
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Le minimum pour afficher un composant seul.
Widget cadre(Widget enfant, {bool immobile = false, bool inverse = false}) => WidgetsApp(
  color: Tons.papier,
  debugShowCheckedModeBanner: false,
  builder: (context, _) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: immobile),
    child: Encrage(
      inverse: inverse,
      child: Overlay.wrap(
        child: ColoredBox(
          color: inverse ? Tons.encre : Tons.papier,
          child: Center(child: FocusScope(autofocus: true, child: enfant)),
        ),
      ),
    ),
  ),
);

/// Les images de référence viennent de Linux : ailleurs, on vérifie seulement que ça se dessine.
Future<void> comparer(String nom) async {
  if (Platform.isLinux) {
    await expectLater(find.byType(WidgetsApp), matchesGoldenFile('images/$nom.png'));
  } else {
    expect(find.byType(WidgetsApp), findsOneWidget);
  }
}
