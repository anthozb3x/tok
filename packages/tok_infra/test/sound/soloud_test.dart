import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domain/tok_domain.dart';
import 'package:tok_infra/tok_infra.dart';

import 'sound_test.dart' show RepositoryAssets;

/// La vraie bibliothèque audio. Une machine sans carte son donne un autre état, jamais une panne.
void main() {
  // SoLoud demande où sont les fichiers provisoires, et les tests n'ont pas de plugins.
  TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (_) async => Directory.systemTemp.path,
  );

  test('MAT-11 MAT-13 le vrai moteur charge la banque et joue 32 notes', () async {
    final piano = Piano(assets: RepositoryAssets());
    addTearDown(piano.close);
    final state = await piano.prepare();
    expect(state, anyOf(SoundState.ready, SoundState.noOutput));
    final voice = [for (var m = 40; m < 72; m++) piano.play(Pitch(m), Force.average)];
    expect(voice.nonNulls, hasLength(state == SoundState.ready ? 32 : 0));
    expect(voice.nonNulls.toSet(), hasLength(voice.nonNulls.length));
    for (final v in voice) {
      if (v != null) piano.release(v);
    }
    debugPrintSynchronously('moteur audio : ${state.name}');
  });
}
