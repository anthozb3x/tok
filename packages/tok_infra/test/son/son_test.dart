import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domaine/tok_domaine.dart';
import 'package:tok_infra/src/midi/traduction.dart';
import 'package:tok_infra/src/son/banque.dart';
import 'package:tok_infra/src/son/moteur_audio.dart';
import 'package:tok_infra/tok_infra.dart';

const sons = '../../app/assets/sons';

/// Lit les vrais fichiers de l'app, et compte les lectures.
class AssetsDuDepot extends CachingAssetBundle {
  AssetsDuDepot([this.dossier = sons]);
  final String dossier;
  int lectures = 0;

  @override
  Future<ByteData> load(String cle) async {
    lectures++;
    final fichier = File('$dossier/${cle.split('/').last}');
    if (!fichier.existsSync()) throw FlutterError('asset absent : $cle');
    return ByteData.sublistView(fichier.readAsBytesSync());
  }
}

class MoteurFaux implements MoteurAudio {
  MoteurFaux({this.sansSortie = false});
  final bool sansSortie;
  final charges = <String, int>{};
  final joues = <(String, double, double)>[];
  final eteints = <(int, Duration)>[];
  int voix = 0;

  @override
  Future<void> ouvrir({required int voix}) async {
    if (sansSortie) throw Exception('aucune sortie');
    this.voix = voix;
  }

  @override
  Future<void> charger(String nom, Uint8List octets) async => charges[nom] = octets.length;
  @override
  int jouer(String nom, {double volume = 1, double vitesse = 1}) {
    joues.add((nom, volume, vitesse));
    return joues.length;
  }

  @override
  void eteindre(int voix, Duration fondu) => eteints.add((voix, fondu));
  @override
  void regler(double volume) {}
  @override
  Duration get tampon => Duration.zero;
  @override
  List<String> get sorties => const ['Casque'];
  @override
  Future<void> choisirSortie(String? nom) async => throw Exception('partie');
  @override
  Future<void> fermer() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('MAT-07 le volume et le timbre suivent la force', () {
    Echantillon son(double f) => Banque.choisir(Hauteur(60), Force(f));
    expect(
      [
        for (final f in [0.1, 0.4, 0.7, 1.0]) son(f).fichier,
      ],
      ['60_1', '60_2', '60_3', '60_4'],
    );
    expect(son(0.45).volume, greaterThan(son(0.3).volume));
    // Une note absente vient de sa voisine, jouée un peu plus vite ou plus lentement.
    final si = Banque.choisir(Hauteur(61), Force.moyenne);
    expect(si.fichier, '60_3');
    expect(si.vitesse, closeTo(1.0595, 0.0001));
    for (var midi = 0; midi < 128; midi++) {
      final e = Banque.choisir(Hauteur(midi), Force(0));
      expect(Banque.fichiers, contains(e.fichier));
      if (midi >= 21 && midi <= 108) expect(e.vitesse, inInclusiveRange(0.94, 1.06));
    }
  });

  test('MAT-07 la banque est complète, légère et créditée', () {
    var poids = 0;
    for (final nom in Banque.fichiers) {
      final f = File('$sons/$nom.ogg');
      expect(f.readAsBytesSync().take(4), 'OggS'.codeUnits);
      poids += f.lengthSync();
    }
    expect(poids, lessThan(60 * 1000 * 1000));
    final credits = File('$sons/CREDITS.md').readAsStringSync();
    expect(credits, allOf(contains('Alexander Holm'), contains('CC-BY 3.0')));
  });

  test('MAT-08 relâcher une touche fond le son au lieu de le couper', () async {
    final moteur = MoteurFaux();
    final piano = Piano(moteur: moteur, assets: AssetsDuDepot());
    await piano.preparer();
    piano.relacher(piano.jouer(Hauteur(60), Force.moyenne)!);
    expect(moteur.eteints.single.$2.inMilliseconds, inInclusiveRange(80, 400));
  });

  test('MAT-10 tout est en mémoire avant de jouer', () async {
    final assets = AssetsDuDepot();
    final moteur = MoteurFaux();
    final piano = Piano(moteur: moteur, assets: assets);
    expect(piano.jouer(Hauteur(60), Force.moyenne), isNull);
    expect(await piano.preparer(), EtatSon.pret);
    expect(moteur.charges, hasLength(Banque.fichiers.length));
    final avant = assets.lectures;
    for (var midi = 21; midi <= 108; midi++) {
      piano.jouer(Hauteur(midi), Force.moyenne);
    }
    expect(assets.lectures, avant);
  });

  test('MAT-11 au moins 32 notes sonnent ensemble', () async {
    final moteur = MoteurFaux();
    final piano = Piano(moteur: moteur, assets: AssetsDuDepot());
    await piano.preparer();
    expect(moteur.voix, greaterThanOrEqualTo(32));
    final instrument = Instrument(piano);
    for (var midi = 40; midi < 72; midi++) {
      instrument.enfoncer(Hauteur(midi), Force.moyenne);
    }
    expect(moteur.joues, hasLength(32));
    expect(moteur.eteints, isEmpty);
  });

  test('MAT-12 du message MIDI à l’ordre de jouer : moins de 2 ms', () async {
    final moteur = MoteurFaux();
    final piano = Piano(moteur: moteur, assets: AssetsDuDepot());
    await piano.preparer();
    final instrument = Instrument(piano);
    final entree = StreamController<MidiPacket>(sync: true);
    addTearDown(entree.close);
    final clavier = MidiDevice('a', 'a', MidiDeviceType.serial, true);
    entree.stream.listen((p) {
      final geste = traduireMidi(p.data, Duration.zero);
      if (geste is NoteJouee) instrument.enfoncer(geste.hauteur, geste.force);
    });
    final chrono = Stopwatch()..start();
    for (var i = 0; i < 1000; i++) {
      entree.add(MidiPacket(Uint8List.fromList([0x90, 40 + i % 40, 90]), 0, clavier));
    }
    expect(moteur.joues, hasLength(1000));
    expect(chrono.elapsedMicroseconds / 1000, lessThan(2000));
  });

  test('MAT-13 sans carte son ou sans banque, le piano se tait et l’explique', () async {
    final sansSortie = Piano(moteur: MoteurFaux(sansSortie: true), assets: AssetsDuDepot());
    final sansBanque = Piano(moteur: MoteurFaux(), assets: AssetsDuDepot('/absent'));
    for (final (piano, etat) in [
      (sansSortie, EtatSon.sansSortie),
      (sansBanque, EtatSon.sansBanque),
    ]) {
      expect(await piano.preparer(), etat);
      expect(etat.message, endsWith('.'));
      expect(piano.jouer(Hauteur(60), Force.moyenne), isNull);
      piano
        ..battre(premier: true)
        ..regler(0.5);
      await piano.choisirSortie('x');
      await piano.fermer();
    }
    expect(sansSortie.sorties, isEmpty);
  });

  test('MAT-13 des réglages abîmés sont mis de côté', () async {
    final tmp = Directory.systemTemp.createTempSync('tok');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final fichier = File('${tmp.path}/reglages.json')..writeAsStringSync('{"volume": 0.');
    final depot = DepotReglagesFichier(fichier.path);
    expect((await depot.lire()).volume, 0.7);
    expect(File('${fichier.path}.abime').existsSync(), isTrue);
    fichier.writeAsStringSync('{"volume": 9, "noms": "grec", "grave": 60, "aigue": 61}');
    final lus = await depot.lire();
    expect((lus.volume, lus.noms, lus.etendue), (1, NomDesNotes.francais, EtendueClavier.complete));
  });
}
