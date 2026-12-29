import 'dart:typed_data';

import 'package:flutter_soloud/flutter_soloud.dart';

/// Ce que Tok demande à une bibliothèque audio.
abstract interface class MoteurAudio {
  /// Lève une [Exception] s'il n'y a pas de sortie audio.
  Future<void> ouvrir({required int voix});
  Future<void> charger(String nom, Uint8List octets);
  int jouer(String nom, {double volume = 1, double vitesse = 1});
  void eteindre(int voix, Duration fondu);
  void regler(double volume);
  Duration get tampon;
  List<String> get sorties;
  Future<void> choisirSortie(String? nom);
  Future<void> fermer();
}

class MoteurSoloud implements MoteurAudio {
  static const _frequence = 44100;
  static const _tampon = 256;

  final _soloud = SoLoud.instance;
  final _sons = <String, AudioSource>{};

  @override
  Future<void> ouvrir({required int voix}) async {
    await _soloud.init(sampleRate: _frequence, bufferSize: _tampon);
    _soloud.setMaxActiveVoiceCount(voix);
  }

  @override
  Future<void> charger(String nom, Uint8List octets) async {
    // « disk » garde ici les octets compressés en mémoire : le disque n'est jamais lu.
    _sons[nom] = await _soloud.loadMem('$nom.ogg', octets, mode: LoadMode.disk);
  }

  @override
  int jouer(String nom, {double volume = 1, double vitesse = 1}) =>
      _soloud.play(_sons[nom]!, volume: volume, scale: vitesse).id;

  @override
  void eteindre(int voix, Duration fondu) {
    final son = SoundHandle(voix);
    _soloud
      ..fadeVolume(son, 0, fondu)
      ..scheduleStop(son, fondu);
  }

  @override
  void regler(double volume) => _soloud.setGlobalVolume(volume);

  /// Un petit tampon : 256 échantillons font 6 ms.
  @override
  Duration get tampon => const Duration(microseconds: _tampon * 1000000 ~/ _frequence);

  @override
  List<String> get sorties => [for (final s in _soloud.listPlaybackDevices()) s.name];

  @override
  Future<void> choisirSortie(String? nom) => _soloud.changeDevice(
    newDevice: _soloud.listPlaybackDevices().where((s) => s.name == nom).firstOrNull,
  );

  @override
  Future<void> fermer() => _soloud.deinitAsync();
}
