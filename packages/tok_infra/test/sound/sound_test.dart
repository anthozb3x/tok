import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domain/tok_domain.dart';
import 'package:tok_infra/src/midi/traduction.dart';
import 'package:tok_infra/src/sound/bank.dart';
import 'package:tok_infra/src/sound/audio_engine.dart';
import 'package:tok_infra/tok_infra.dart';

const sounds = '../../app/assets/sons';

/// Lit les vrais fichiers de l'app, et compte les lectures.
class RepositoryAssets extends CachingAssetBundle {
  RepositoryAssets([this.folder = sounds]);
  final String folder;
  int reads = 0;

  @override
  Future<ByteData> load(String clef) async {
    reads++;
    final file = File('$folder/${clef.split('/').last}');
    if (!file.existsSync()) throw FlutterError('asset absent : $clef');
    return ByteData.sublistView(file.readAsBytesSync());
  }
}

class FakeEngine implements AudioEngine {
  FakeEngine({this.noOutput = false});
  final bool noOutput;
  final loaded = <String, int>{};
  final played = <(String, double, double)>[];
  final off = <(int, Duration)>[];
  int voice = 0;

  @override
  Future<void> open({required int voice}) async {
    if (noOutput) throw Exception('aucune sortie');
    this.voice = voice;
  }

  @override
  Future<void> load(String name, Uint8List octets) async => loaded[name] = octets.length;
  @override
  int play(String name, {double volume = 1, double speed = 1}) {
    played.add((name, volume, speed));
    return played.length;
  }

  @override
  void turnOff(int voice, Duration fade) => off.add((voice, fade));
  @override
  void adjust(double volume) {}
  @override
  Duration get buffer => Duration.zero;
  @override
  List<String> get outputs => const ['Casque'];
  @override
  Future<void> chooseOutput(String? name) async => throw Exception('partie');
  @override
  Future<void> close() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('MAT-07 le volume et le timbre suivent la force', () {
    Sample sound(double f) => SampleBank.choose(Pitch(60), Force(f));
    expect(
      [
        for (final f in [0.1, 0.4, 0.7, 1.0]) sound(f).file,
      ],
      ['60_1', '60_2', '60_3', '60_4'],
    );
    expect(sound(0.45).volume, greaterThan(sound(0.3).volume));
    // Une note absente vient de sa voisine, jouée un peu plus vite ou plus lentement.
    final when = SampleBank.choose(Pitch(61), Force.average);
    expect(when.file, '60_3');
    expect(when.speed, closeTo(1.0595, 0.0001));
    for (var midi = 0; midi < 128; midi++) {
      final e = SampleBank.choose(Pitch(midi), Force(0));
      expect(SampleBank.files, contains(e.file));
      if (midi >= 21 && midi <= 108) expect(e.speed, inInclusiveRange(0.94, 1.06));
    }
  });

  test('MAT-07 la banque est complète, légère et créditée', () {
    var weight = 0;
    for (final name in SampleBank.files) {
      final f = File('$sounds/$name.ogg');
      expect(f.readAsBytesSync().take(4), 'OggS'.codeUnits);
      weight += f.lengthSync();
    }
    expect(weight, lessThan(60 * 1000 * 1000));
    final credits = File('$sounds/CREDITS.md').readAsStringSync();
    expect(credits, allOf(contains('Alexander Holm'), contains('CC-BY 3.0')));
  });

  test('MAT-08 relâcher une touche fond le son au lieu de le couper', () async {
    final engine = FakeEngine();
    final piano = Piano(engine: engine, assets: RepositoryAssets());
    await piano.prepare();
    piano.release(piano.play(Pitch(60), Force.average)!);
    expect(engine.off.single.$2.inMilliseconds, inInclusiveRange(80, 400));
  });

  test('MAT-10 tout est en mémoire avant de jouer', () async {
    final assets = RepositoryAssets();
    final engine = FakeEngine();
    final piano = Piano(engine: engine, assets: assets);
    expect(piano.play(Pitch(60), Force.average), isNull);
    expect(await piano.prepare(), SoundState.ready);
    expect(engine.loaded, hasLength(SampleBank.files.length));
    final before = assets.reads;
    for (var midi = 21; midi <= 108; midi++) {
      piano.play(Pitch(midi), Force.average);
    }
    expect(assets.reads, before);
  });

  test('MAT-11 au moins 32 notes sonnent ensemble', () async {
    final engine = FakeEngine();
    final piano = Piano(engine: engine, assets: RepositoryAssets());
    await piano.prepare();
    expect(engine.voice, greaterThanOrEqualTo(32));
    final instrument = Instrument(piano);
    for (var midi = 40; midi < 72; midi++) {
      instrument.press(Pitch(midi), Force.average);
    }
    expect(engine.played, hasLength(32));
    expect(engine.off, isEmpty);
  });

  test('MAT-12 du message MIDI à l’ordre de jouer : moins de 2 ms', () async {
    final engine = FakeEngine();
    final piano = Piano(engine: engine, assets: RepositoryAssets());
    await piano.prepare();
    final instrument = Instrument(piano);
    final input = StreamController<MidiPacket>(sync: true);
    addTearDown(input.close);
    final keyboard = MidiDevice('a', 'a', MidiDeviceType.serial, true);
    input.stream.listen((p) {
      final gesture = translateMidi(p.data, Duration.zero);
      if (gesture is NotePlayed) instrument.press(gesture.pitch, gesture.force);
    });
    final stopwatch = Stopwatch()..start();
    for (var i = 0; i < 1000; i++) {
      input.add(MidiPacket(Uint8List.fromList([0x90, 40 + i % 40, 90]), 0, keyboard));
    }
    expect(engine.played, hasLength(1000));
    expect(stopwatch.elapsedMicroseconds / 1000, lessThan(2000));
  });

  test('MAT-13 sans carte son ou sans banque, le piano se tait et l’explique', () async {
    final noOutput = Piano(engine: FakeEngine(noOutput: true), assets: RepositoryAssets());
    final withoutBank = Piano(engine: FakeEngine(), assets: RepositoryAssets('/absent'));
    for (final (piano, state) in [
      (noOutput, SoundState.noOutput),
      (withoutBank, SoundState.withoutBank),
    ]) {
      expect(await piano.prepare(), state);
      expect(state.message, endsWith('.'));
      expect(piano.play(Pitch(60), Force.average), isNull);
      piano
        ..beat(first: true)
        ..adjust(0.5);
      await piano.chooseOutput('x');
      await piano.close();
    }
    expect(noOutput.outputs, isEmpty);
  });

  test('MAT-13 des réglages abîmés sont mis de côté', () async {
    final tmp = Directory.systemTemp.createTempSync('tok');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final file = File('${tmp.path}/reglages.json')..writeAsStringSync('{"volume": 0.');
    final repository = FileSettingsRepository(file.path);
    expect((await repository.read()).volume, 0.7);
    expect(File('${file.path}.abime').existsSync(), isTrue);
    file.writeAsStringSync('{"volume": 9, "noms": "grec", "grave": 60, "aigue": 61}');
    final read = await repository.read();
    expect((read.volume, read.names, read.range), (1, NoteNames.french, KeyboardRange.complete));
  });
}
