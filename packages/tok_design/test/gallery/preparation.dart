import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_design/tok_design.dart';

/// Tests only show squares until the real fonts are loaded.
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

/// The minimum to show a single component.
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

/// The reference pictures come from Linux: elsewhere, we only check that it draws.
Future<void> compare(String name) async {
  if (Platform.isLinux) {
    await expectLater(find.byType(WidgetsApp), matchesGoldenFile('images/$name.png'));
  } else {
    expect(find.byType(WidgetsApp), findsOneWidget);
  }
}
