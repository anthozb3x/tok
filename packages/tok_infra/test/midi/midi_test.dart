import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart';
import 'package:flutter_midi_command_platform_interface/flutter_midi_command_platform_interface.dart'
    show MidiCommandPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domaine/tok_domaine.dart';
import 'package:tok_infra/tok_infra.dart';

/// Un ordinateur où l'on branche des claviers à la main.
class SystemeFaux extends MidiCommandPlatform {
  final appareils = <MidiDevice>[];
  final paquets = StreamController<MidiPacket>.broadcast(sync: true);
  final changements = StreamController<MidiSetupChange>.broadcast();
  final connectes = <String>[];

  @override
  Future<List<MidiDevice>?> get devices async => [...appareils];
  @override
  Stream<MidiPacket>? get onMidiDataReceived => paquets.stream;
  @override
  Stream<MidiSetupChange>? get onMidiSetupChanged => changements.stream;
  @override
  Future<void> connectToDevice(MidiDevice device, {List<MidiPort>? ports}) async {
    connectes.add(device.id);
    device.connected = true;
  }

  @override
  void disconnectDevice(MidiDevice device) => connectes.remove(device.id);
  @override
  void teardown() {}

  Future<void> brancher(String id, [String? nom]) {
    appareils.add(MidiDevice(id, nom ?? 'Clavier $id', MidiDeviceType.serial, false));
    return _signaler(MidiSetupChange.deviceAppeared);
  }

  Future<void> debrancher(String id) {
    appareils.removeWhere((a) => a.id == id);
    return _signaler(MidiSetupChange.deviceDisappeared);
  }

  Future<void> _signaler(MidiSetupChange c) async {
    changements.add(c);
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }

  void envoyer(String id, List<int> octets) => paquets.add(
    MidiPacket(Uint8List.fromList(octets), 0, appareils.firstWhere((a) => a.id == id)),
  );
}

class HorlogeFixe implements Horloge {
  @override
  Duration maintenant = const Duration(seconds: 7);
}

void main() {
  late SystemeFaux systeme;
  late PriseMidiUsb prise;
  late List<Geste> gestes;
  late List<EvenementMateriel> evenements;

  setUp(() {
    MidiCommand.resetForTest();
    MidiCommand.setPlatformOverride(systeme = SystemeFaux());
    prise = PriseMidiUsb(HorlogeFixe());
    prise.gestes.listen((gestes = []).add);
    prise.evenements.listen((evenements = []).add);
  });
  tearDown(() => prise.fermer());

  test('MAT-01 les claviers sont listés, un seul est écouté, le préféré d’abord', () async {
    await systeme.brancher('w', 'Microsoft GS Wavetable Synth');
    await systeme.brancher('a');
    await systeme.brancher('b');
    await prise.ouvrir(prefere: 'b');
    expect(prise.claviers.map((c) => c.id), ['a', 'b']);
    expect(prise.actif!.nom, 'Clavier b');
    await prise.choisir(prise.claviers.first);
    expect(systeme.connectes, ['a']);
    systeme.envoyer('b', [0x90, 60, 90]);
    expect(gestes, isEmpty);
  });

  test('MAT-01 le clavier choisi est mémorisé', () async {
    final tmp = Directory.systemTemp.createTempSync('tok');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final chemin = '${tmp.path}/reglages.json';
    await DepotReglagesFichier(chemin).garder(const Reglages(clavier: 'b'));
    expect((await DepotReglagesFichier(chemin).lire()).clavier, 'b');
  });

  test('MAT-02 brancher et débrancher se voient sans relancer', () async {
    await prise.ouvrir();
    expect(prise.actif, isNull);
    await systeme.brancher('a');
    expect(evenements.single, isA<ClavierBranche>());
    await systeme.debrancher('a');
    expect(evenements.last, isA<ClavierDebranche>());
    expect(evenements.last.clavier.id, 'a');
    await systeme.brancher('a');
    expect(evenements, hasLength(3));
    // Un autre clavier qui part ne change rien.
    await systeme.brancher('b');
    await systeme.debrancher('b');
    expect(evenements, hasLength(3));
  });

  test('MAT-03 une touche devient une note avec hauteur, force et heure', () async {
    await systeme.brancher('a');
    await prise.ouvrir();
    systeme
      ..envoyer('a', [0x93, 60, 127])
      ..envoyer('a', [0x90, 60, 0])
      ..envoyer('a', [0x80, 62, 40])
      ..envoyer('a', [0xF8])
      ..envoyer('a', [0xE0, 0, 64]);
    final notes = gestes.cast<NoteJouee>();
    expect(notes.map((n) => (n.hauteur.midi, n.enfoncee)), [(60, true), (60, false), (62, false)]);
    expect(notes.first.force.valeur, 1);
    expect(notes.first.heure, const Duration(seconds: 7));
  });

  test('MAT-04 le contrôleur 64 est la pédale', () async {
    await systeme.brancher('a');
    await prise.ouvrir();
    for (final valeur in [127, 64, 63, 0]) {
      systeme.envoyer('a', [0xB0, 64, valeur]);
    }
    systeme.envoyer('a', [0xB0, 1, 127]);
    expect(gestes.map((g) => (g as PedaleJouee).enfoncee), [true, true, false, false]);
  });

  test('MAT-13 sans système MIDI, l’app reste debout', () async {
    MidiCommand.resetForTest();
    TestWidgetsFlutterBinding.ensureInitialized();
    final muette = PriseMidiUsb(HorlogeFixe());
    await muette.ouvrir();
    expect(muette.claviers, isEmpty);
    expect(muette.actif, isNull);
  });

  testWidgets('MAT-05 le clavier du PC et la souris sont des sources de notes', (tester) async {
    final pc = ClavierDuPc(HorlogeFixe())..ouvrir();
    addTearDown(pc.fermer);
    final ecran = ClavierDeLEcran(HorlogeFixe());
    final notes = <(int, bool)>[];
    final reunies = SourcesReunies([pc, ecran]);
    reunies.gestes.listen((g) {
      if (g is NoteJouee) notes.add((g.hauteur.midi, g.enfoncee));
    });
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA, physicalKey: PhysicalKeyboardKey.keyA);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.keyA, physicalKey: PhysicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA, physicalKey: PhysicalKeyboardKey.keyA);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyW, physicalKey: PhysicalKeyboardKey.keyW);
    // Une octave plus bas.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ, physicalKey: PhysicalKeyboardKey.keyZ);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA, physicalKey: PhysicalKeyboardKey.keyA);
    ecran
      ..enfoncer(72)
      ..relacher(72);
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
    pc.actif = false;
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA, physicalKey: PhysicalKeyboardKey.keyA);
    expect(notes, isEmpty);
  });

  testWidgets('MAT-05 écrire un titre ne joue pas de notes', (tester) async {
    final pc = ClavierDuPc(HorlogeFixe())..ouvrir();
    addTearDown(pc.fermer);
    var notes = 0;
    pc.gestes.listen((_) => notes++);
    final focus = FocusNode();
    final texte = TextEditingController();
    addTearDown(focus.dispose);
    addTearDown(texte.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: EditableText(
          controller: texte,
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
