import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart';
import 'package:flutter_midi_command_platform_interface/flutter_midi_command_platform_interface.dart'
    show MidiCommandPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domain/tok_domain.dart';
import 'package:tok_infra/tok_infra.dart';

/// Un ordinateur où l'on branche des claviers à la main.
class FakeSystem extends MidiCommandPlatform {
  final plugged = <MidiDevice>[];
  final packages = StreamController<MidiPacket>.broadcast(sync: true);
  final changes = StreamController<MidiSetupChange>.broadcast();
  final connected = <String>[];

  @override
  Future<List<MidiDevice>?> get devices async => [...plugged];
  @override
  Stream<MidiPacket>? get onMidiDataReceived => packages.stream;
  @override
  Stream<MidiSetupChange>? get onMidiSetupChanged => changes.stream;
  @override
  Future<void> connectToDevice(MidiDevice device, {List<MidiPort>? ports}) async {
    connected.add(device.id);
    device.connected = true;
  }

  @override
  void disconnectDevice(MidiDevice device) => connected.remove(device.id);
  @override
  void teardown() {}

  Future<void> plugIn(String id, [String? name]) {
    plugged.add(MidiDevice(id, name ?? 'Clavier $id', MidiDeviceType.serial, false));
    return _report(MidiSetupChange.deviceAppeared);
  }

  Future<void> unplug(String id) {
    plugged.removeWhere((a) => a.id == id);
    return _report(MidiSetupChange.deviceDisappeared);
  }

  Future<void> _report(MidiSetupChange c) async {
    changes.add(c);
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }

  void send(String id, List<int> octets) => packages.add(
    MidiPacket(Uint8List.fromList(octets), 0, plugged.firstWhere((a) => a.id == id)),
  );
}

class FixedClock implements Clock {
  @override
  Duration now = const Duration(seconds: 7);
}

void main() {
  late FakeSystem system;
  late UsbMidiInput take;
  late List<Gesture> gestures;
  late List<HardwareEvent> events;

  setUp(() {
    MidiCommand.resetForTest();
    MidiCommand.setPlatformOverride(system = FakeSystem());
    take = UsbMidiInput(FixedClock());
    take.gestures.listen((gestures = []).add);
    take.events.listen((events = []).add);
  });
  tearDown(() => take.close());

  test('MAT-01 les claviers sont listés, un seul est écouté, le préféré d’abord', () async {
    await system.plugIn('w', 'Microsoft GS Wavetable Synth');
    await system.plugIn('a');
    await system.plugIn('b');
    await take.open(preferred: 'b');
    expect(take.keyboards.map((c) => c.id), ['a', 'b']);
    expect(take.active!.name, 'Clavier b');
    await take.choose(take.keyboards.first);
    expect(system.connected, ['a']);
    system.send('b', [0x90, 60, 90]);
    expect(gestures, isEmpty);
  });

  test('MAT-01 le clavier choisi est mémorisé', () async {
    final tmp = Directory.systemTemp.createTempSync('tok');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final path = '${tmp.path}/reglages.json';
    await FileSettingsRepository(path).keep(const Settings(keyboard: 'b'));
    expect((await FileSettingsRepository(path).read()).keyboard, 'b');
  });

  test('MAT-02 brancher et débrancher se voient sans relancer', () async {
    await take.open();
    expect(take.active, isNull);
    await system.plugIn('a');
    expect(events.single, isA<KeyboardPlugged>());
    await system.unplug('a');
    expect(events.last, isA<KeyboardUnplugged>());
    expect(events.last.keyboard.id, 'a');
    await system.plugIn('a');
    expect(events, hasLength(3));
    // Un autre clavier qui part ne change rien.
    await system.plugIn('b');
    await system.unplug('b');
    expect(events, hasLength(3));
  });

  test('MAT-03 une touche devient une note avec hauteur, force et heure', () async {
    await system.plugIn('a');
    await take.open();
    system
      ..send('a', [0x93, 60, 127])
      ..send('a', [0x90, 60, 0])
      ..send('a', [0x80, 62, 40])
      ..send('a', [0xF8])
      ..send('a', [0xE0, 0, 64]);
    final notes = gestures.cast<NotePlayed>();
    expect(notes.map((n) => (n.pitch.midi, n.pressed)), [(60, true), (60, false), (62, false)]);
    expect(notes.first.force.value, 1);
    expect(notes.first.time, const Duration(seconds: 7));
  });

  test('MAT-04 le contrôleur 64 est la pédale', () async {
    await system.plugIn('a');
    await take.open();
    for (final value in [127, 64, 63, 0]) {
      system.send('a', [0xB0, 64, value]);
    }
    system.send('a', [0xB0, 1, 127]);
    expect(gestures.map((g) => (g as PedalPlayed).pressed), [true, true, false, false]);
  });

  test('MAT-13 sans système MIDI, l’app reste debout', () async {
    MidiCommand.resetForTest();
    TestWidgetsFlutterBinding.ensureInitialized();
    final mute = UsbMidiInput(FixedClock());
    await mute.open();
    expect(mute.keyboards, isEmpty);
    expect(mute.active, isNull);
  });

  testWidgets('MAT-05 le clavier du PC et la souris sont des sources de notes', (tester) async {
    final pc = PcKeyboard(FixedClock())..open();
    addTearDown(pc.close);
    final screen = ScreenKeyboard(FixedClock());
    final notes = <(int, bool)>[];
    final merged = MergedSources([pc, screen]);
    merged.gestures.listen((g) {
      if (g is NotePlayed) notes.add((g.pitch.midi, g.pressed));
    });
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA, physicalKey: PhysicalKeyboardKey.keyA);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.keyA, physicalKey: PhysicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA, physicalKey: PhysicalKeyboardKey.keyA);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyW, physicalKey: PhysicalKeyboardKey.keyW);
    // Une octave plus bas.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ, physicalKey: PhysicalKeyboardKey.keyZ);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA, physicalKey: PhysicalKeyboardKey.keyA);
    screen
      ..press(72)
      ..release(72);
    expect(notes, [
      (60, true),
      (60, false),
      (61, true),
      (61, false),
      (48, true),
      (48, false),
      (72, true),
      (72, false),
    ]);
    notes.clear();
    pc.active = false;
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA, physicalKey: PhysicalKeyboardKey.keyA);
    expect(notes, isEmpty);
  });

  testWidgets('MAT-05 écrire un titre ne joue pas de notes', (tester) async {
    final pc = PcKeyboard(FixedClock())..open();
    addTearDown(pc.close);
    var notes = 0;
    pc.gestures.listen((_) => notes++);
    final focus = FocusNode();
    final text = TextEditingController();
    addTearDown(focus.dispose);
    addTearDown(text.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: EditableText(
          controller: text,
          focusNode: focus,
          style: const TextStyle(),
          cursorColor: const Color(0xFF000000),
          backgroundCursorColor: const Color(0xFF000000),
        ),
      ),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA, physicalKey: PhysicalKeyboardKey.keyA);
    expect(notes, 0);
  });
}
