import 'dart:typed_data';

import 'package:flutter_soloud/flutter_soloud.dart';

/// Ce que Tok demande à une bibliothèque audio.
abstract interface class AudioEngine {
  /// Lève une [Exception] s'il n'y a pas de sortie audio.
  Future<void> open({required int voice});
  Future<void> load(String name, Uint8List octets);
  int play(String name, {double volume = 1, double speed = 1});
  void turnOff(int voice, Duration fade);
  void adjust(double volume);
  Duration get buffer;
  List<String> get outputs;
  Future<void> chooseOutput(String? name);
  Future<void> close();
}

class SoloudEngine implements AudioEngine {
  static const _frequency = 44100;
  static const _buffer = 256;

  final _soloud = SoLoud.instance;
  final _sounds = <String, AudioSource>{};

  @override
  Future<void> open({required int voice}) async {
    await _soloud.init(sampleRate: _frequency, bufferSize: _buffer);
    _soloud.setMaxActiveVoiceCount(voice);
  }

  @override
  Future<void> load(String name, Uint8List octets) async {
    // « disk » garde ici les octets compressés en mémoire : le disque n'est jamais lu.
    _sounds[name] = await _soloud.loadMem('$name.ogg', octets, mode: LoadMode.disk);
  }

  @override
  int play(String name, {double volume = 1, double speed = 1}) =>
      _soloud.play(_sounds[name]!, volume: volume, scale: speed).id;

  @override
  void turnOff(int voice, Duration fade) {
    final sound = SoundHandle(voice);
    _soloud
      ..fadeVolume(sound, 0, fade)
      ..scheduleStop(sound, fade);
  }

  @override
  void adjust(double volume) => _soloud.setGlobalVolume(volume);

  /// Un petit tampon : 256 échantillons font 6 ms.
  @override
  Duration get buffer => const Duration(microseconds: _buffer * 1000000 ~/ _frequency);

  @override
  List<String> get outputs => [for (final s in _soloud.listPlaybackDevices()) s.name];

  @override
  Future<void> chooseOutput(String? name) => _soloud.changeDevice(
    newDevice: _soloud.listPlaybackDevices().where((s) => s.name == name).firstOrNull,
  );

  @override
  Future<void> close() => _soloud.deinitAsync();
}
