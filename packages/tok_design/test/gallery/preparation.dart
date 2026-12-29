import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_design/tok_design.dart';

/// Les tests n'affichent que des carrés tant que les vraies polices ne sont pas chargées.
Future<void> loadFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const fonts = {
    'Bricolage Grotesque': 'BricolageGrotesque',
    'Onest': 'Onest',
    'Leipzig': 'Leipzig',
  };
  for (final MapEntry(key: family, value: file) in fonts.entries) {
    final octets = rootBundle.load('packages/tok_design/fonts/$file.ttf');
    await (FontLoader('packages/tok_design/$family')..addFont(octets)).load();
  }
}

void adjust(WidgetTester tester, Size window) {
  tester.view
    ..physicalSize = window
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Le minimum pour afficher un composant seul.
Widget frame(Widget child, {bool still = false, bool inverse = false}) => WidgetsApp(
  color: Tones.paper,
  debugShowCheckedModeBanner: false,
  builder: (context, _) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: still),
    child: Inking(
      inverse: inverse,
      child: Overlay.wrap(
        child: ColoredBox(
          color: inverse ? Tones.ink : Tones.paper,
          child: Center(child: FocusScope(autofocus: true, child: child)),
        ),
      ),
    ),
  ),
);

/// Les images de référence viennent de Linux : ailleurs, on vérifie seulement que ça se dessine.
Future<void> compare(String name) async {
  if (Platform.isLinux) {
    await expectLater(find.byType(WidgetsApp), matchesGoldenFile('images/$name.png'));
  } else {
    expect(find.byType(WidgetsApp), findsOneWidget);
  }
}
