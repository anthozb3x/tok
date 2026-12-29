import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_midi_command/flutter_midi_command.dart';
import 'package:tok_domaine/tok_domaine.dart';

import 'traduction.dart';

/// Les claviers MIDI branchés en USB, vus par le système.
class PriseMidiUsb implements PriseMidi {
  PriseMidiUsb(this._horloge, {MidiCommand? midi}) : _midi = midi ?? MidiCommand() {
    _midi.configureTransportPolicy(
      const MidiTransportPolicy(includedTransports: {MidiTransport.native}),
    );
  }

  /// Des entrées que le système ajoute et qui ne sont pas des claviers.
  static final _virtuels = RegExp('wavetable|midi through|virtual raw', caseSensitive: false);

  final MidiCommand _midi;
  final Horloge _horloge;
  // Synchrone : la note part vers le son sans attendre son tour.
  final _gestes = StreamController<Geste>.broadcast(sync: true);
  final _evenements = StreamController<EvenementMateriel>.broadcast();
  final _abonnements = <StreamSubscription<Object>>[];
  List<MidiDevice> _appareils = const [];
  MidiDevice? _actif;
  String? _prefere;
  Future<void> _mise = Future.value();

  @override
  Stream<Geste> get gestes => _gestes.stream;
  @override
  Stream<EvenementMateriel> get evenements => _evenements.stream;
  @override
  List<ClavierMidi> get claviers => [for (final a in _appareils) _clavier(a)];
  @override
  ClavierMidi? get actif => _actif == null ? null : _clavier(_actif!);

  ClavierMidi _clavier(MidiDevice a) => ClavierMidi(a.id, a.name);

  @override
  Future<void> ouvrir({String? prefere}) async {
    _prefere = prefere;
    try {
      final paquets = _midi.onMidiPacketReceived;
      if (paquets != null) _abonnements.add(paquets.listen(_recevoir));
      final changements = _midi.onMidiSetupChanged;
      if (changements != null) _abonnements.add(changements.listen((_) => _actualiser()));
    } on MissingPluginException {
      return;
    }
    await _actualiser();
  }

  void _recevoir(MidiPacket paquet) {
    if (paquet.device.id != _actif?.id) return;
    final geste = traduireMidi(paquet.data, _horloge.maintenant);
    if (geste != null) _gestes.add(geste);
  }

  /// Une mise à jour à la fois, dans l'ordre.
  Future<void> _actualiser() => _mise = _mise.then((_) => _relever());

  Future<void> _relever() async {
    try {
      final tous = await _midi.devices ?? const [];
      _appareils = [
        for (final a in tous)
          if (!_virtuels.hasMatch(a.name)) a,
      ];
    } on PlatformException {
      _appareils = const [];
    } on MissingPluginException {
      _appareils = const [];
    }
    final parti = _actif;
    if (parti != null && !_appareils.any((a) => a.id == parti.id)) {
      _actif = null;
      _evenements.add(ClavierDebranche(_clavier(parti)));
    }
    if (_actif != null || _appareils.isEmpty) return;
    await _ecouter(_appareils.where((a) => a.id == _prefere).firstOrNull ?? _appareils.first);
  }

  @override
  Future<void> choisir(ClavierMidi clavier) => _mise = _mise.then((_) async {
    _prefere = clavier.id;
    if (_actif?.id == clavier.id) return;
    final voulu = _appareils.where((a) => a.id == clavier.id).firstOrNull;
    if (voulu == null) return;
    if (_actif != null) _midi.disconnectDevice(_actif!);
    _actif = null;
    await _ecouter(voulu);
  });

  Future<void> _ecouter(MidiDevice appareil) async {
    try {
      await _midi.connectToDevice(appareil);
      _actif = appareil;
      _evenements.add(ClavierBranche(_clavier(appareil)));
    } on Exception {
      // Pris par une autre app : on réessaiera au prochain changement.
    }
  }

  @override
  Future<void> fermer() async {
    for (final a in _abonnements) {
      await a.cancel();
    }
    if (_actif != null) _midi.disconnectDevice(_actif!);
    await _gestes.close();
    await _evenements.close();
  }
}
