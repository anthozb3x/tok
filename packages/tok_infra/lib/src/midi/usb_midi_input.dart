import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart';
import 'package:tok_domain/tok_domain.dart';

import 'translation.dart';

/// The MIDI keyboards plugged in by USB, as seen by the system.
class UsbMidiInput implements MidiInput {
  UsbMidiInput(this._clock, {MidiCommand? midi}) : _midi = midi ?? MidiCommand() {
    _midi.configureTransportPolicy(
      const MidiTransportPolicy(includedTransports: {MidiTransport.native}),
    );
  }

  /// Inputs the system adds that are not keyboards.
  static final _virtual = RegExp('wavetable|midi through|virtual raw', caseSensitive: false);

  final MidiCommand _midi;
  final Clock _clock;
  // Synchronous: the note goes to the sound without waiting its turn.
  final _gestures = StreamController<Gesture>.broadcast(sync: true);
  final _events = StreamController<HardwareEvent>.broadcast();
  final _subscriptions = <StreamSubscription<Object>>[];
  List<MidiDevice> _devices = const [];
  MidiDevice? _active;
  String? _preferred;
  Future<void> _put = Future.value();

  @override
  Stream<Gesture> get gestures => _gestures.stream;
  @override
  Stream<HardwareEvent> get events => _events.stream;
  @override
  List<MidiKeyboard> get keyboards => [for (final a in _devices) _keyboard(a)];
  @override
  MidiKeyboard? get active => _active == null ? null : _keyboard(_active!);

  MidiKeyboard _keyboard(MidiDevice a) => MidiKeyboard(a.id, a.name);

  @override
  Future<void> open({String? preferred}) async {
    _preferred = preferred;
    try {
      final packages = _midi.onMidiPacketReceived;
      if (packages != null) _subscriptions.add(packages.listen(_receive));
      final changes = _midi.onMidiSetupChanged;
      if (changes != null) _subscriptions.add(changes.listen((_) => _refresh()));
    } on MissingPluginException {
      return;
    }
    await _refresh();
  }

  void _receive(MidiPacket package) {
    if (package.device.id != _active?.id) return;
    final gesture = translateMidi(package.data, _clock.now);
    if (gesture != null) _gestures.add(gesture);
  }

  /// One update at a time, in order.
  Future<void> _refresh() => _put = _put.then((_) => _raise());

  Future<void> _raise() async {
    try {
      final all = await _midi.devices ?? const [];
      _devices = [
        for (final a in all)
          if (!_virtual.hasMatch(a.name)) a,
      ];
    } on PlatformException {
      _devices = const [];
    } on MissingPluginException {
      _devices = const [];
    }
    final gone = _active;
    if (gone != null && !_devices.any((a) => a.id == gone.id)) {
      _active = null;
      _events.add(KeyboardUnplugged(_keyboard(gone)));
    }
    if (_active != null || _devices.isEmpty) return;
    await _listen(_devices.where((a) => a.id == _preferred).firstOrNull ?? _devices.first);
  }

  @override
  Future<void> choose(MidiKeyboard keyboard) => _put = _put.then((_) async {
    _preferred = keyboard.id;
    if (_active?.id == keyboard.id) return;
    final wanted = _devices.where((a) => a.id == keyboard.id).firstOrNull;
    if (wanted == null) return;
    if (_active != null) _midi.disconnectDevice(_active!);
    _active = null;
    await _listen(wanted);
  });

  Future<void> _listen(MidiDevice device) async {
    try {
      await _midi.connectToDevice(device);
      _active = device;
      _events.add(KeyboardPlugged(_keyboard(device)));
    } on Exception {
      // Taken by another app: we will try again at the next change.
    }
  }

  @override
  Future<void> close() async {
    for (final a in _subscriptions) {
      await a.cancel();
    }
    if (_active != null) _midi.disconnectDevice(_active!);
    await _gestures.close();
    await _events.close();
  }
}
