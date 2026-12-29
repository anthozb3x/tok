import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tok_domain/tok_domain.dart';

import 'bank.dart';
import 'audio_engine.dart';

/// Le piano à queue de Tok. Sans carte son ou sans banque, il se tait.
class Piano implements SoundOutput {
  Piano({AudioEngine? engine, this.folder = 'assets/sons', AssetBundle? assets})
    : _engine = engine ?? SoloudEngine(),
      _assets = assets ?? rootBundle;

  static const maxVoice = 64;
  static const fade = Duration(milliseconds: 180);

  final AudioEngine _engine;
  final AssetBundle _assets;
  final String folder;
  bool _open = false;
  bool _ready = false;

  @override
  Future<SoundState> prepare() async {
    if (!await _succeeds('ouvrir la sortie', () => _engine.open(voice: maxVoice))) {
      return SoundState.noOutput;
    }
    _open = true;
    if (!await _succeeds('charger la banque', _load)) return SoundState.withoutBank;
    _ready = true;
    return SoundState.ready;
  }

  Future<void> _load() async {
    for (final name in SampleBank.files) {
      final octets = await _assets.load('$folder/$name.ogg');
      await _engine.load(name, Uint8List.sublistView(octets));
    }
  }

  /// Une bibliothèque native ou un asset absent lève une erreur, pas une exception :
  /// les deux sont attrapées, mais la cause reste dans le journal de l'app.
  Future<bool> _succeeds(String what, Future<void> Function() gesture) async {
    try {
      await gesture();
      return true;
      // ignore: avoid_catches_without_on_clauses
    } catch (e) {
      debugPrint('Son, $what : $e');
      return false;
    }
  }

  @override
  Voice? play(Pitch pitch, Force force) {
    if (!_ready) return null;
    final sound = SampleBank.choose(pitch, force);
    return Voice(_engine.play(sound.file, volume: sound.volume, speed: sound.speed));
  }

  @override
  void release(Voice voice) {
    if (_ready) _engine.turnOff(voice.id, fade);
  }

  @override
  void beat({required bool first}) {
    if (_ready) _engine.play(first ? SampleBank.downbeat : SampleBank.otherTime, volume: 0.5);
  }

  @override
  void adjust(double volume) {
    if (_open) _engine.adjust(volume.clamp(0, 1).toDouble());
  }

  @override
  Duration get buffer => _engine.buffer;

  @override
  List<String> get outputs {
    try {
      return _open ? _engine.outputs : const [];
    } on Exception {
      return const [];
    }
  }

  @override
  Future<void> chooseOutput(String? name) async {
    if (!_open) return;
    try {
      await _engine.chooseOutput(name);
    } on Exception {
      // La sortie a disparu entre-temps : on garde celle qui marche.
    }
  }

  @override
  Future<void> close() async {
    if (_open) await _engine.close();
    _open = _ready = false;
  }
}
