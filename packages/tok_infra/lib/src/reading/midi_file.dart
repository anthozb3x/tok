/// Un événement qui compte pour Tok, à une heure donnée en « ticks ».
sealed class MidiEvent {
  const MidiEvent(this.tick);
  final int tick;
}

class MidiNote extends MidiEvent {
  const MidiNote(super.tick, this.midi, this.pressed);
  final int midi;
  final bool pressed;
}

class MidiPedal extends MidiEvent {
  const MidiPedal(super.tick, this.pressed);
  final bool pressed;
}

class MidiTempo extends MidiEvent {
  const MidiTempo(super.tick, this.microsecondsPerBeat);
  final int microsecondsPerBeat;
}

class MidiTimeSignature extends MidiEvent {
  const MidiTimeSignature(super.tick, this.beats, this.unit);
  final int beats;
  final int unit;
}

class MidiTitle extends MidiEvent {
  const MidiTitle(super.tick, this.text);
  final String text;
}

/// Un fichier MIDI standard, réduit à ses événements utiles.
class MidiFile {
  MidiFile._(this.ticksPerBeat, this.tracks);

  factory MidiFile.read(List<int> octets) {
    final stream = _Stream(octets);
    if (stream.text(4) != 'MThd') throw const FormatException('en-tête MIDI absent');
    final headerSize = stream.whole(4);
    stream.whole(2);
    stream.whole(2);
    final division = stream.whole(2);
    if (division == 0 || division & 0x8000 != 0) {
      throw const FormatException('temps en images par seconde');
    }
    stream.advance(headerSize - 6);
    final tracks = <List<MidiEvent>>[];
    while (stream.remaining >= 8) {
      final type = stream.text(4);
      final block = stream.block(stream.whole(4));
      if (type == 'MTrk') tracks.add(_readTrack(block));
    }
    return MidiFile._(division, tracks);
  }

  final int ticksPerBeat;
  final List<List<MidiEvent>> tracks;

  /// Le canal 10, compté à partir de 0 : la batterie.
  static const _drums = 9;

  static List<MidiEvent> _readTrack(_Stream stream) {
    final events = <MidiEvent>[];
    var tick = 0;
    var status = 0;
    while (stream.remaining > 0) {
      tick += stream.variable();
      if (stream.see >= 0x80) status = stream.octet();
      if (status == 0xFF) {
        final type = stream.octet();
        final data = stream.block(stream.variable());
        if (type == 0x2F) break;
        final meta = _meta(tick, type, data);
        if (meta != null) events.add(meta);
      } else if (status >= 0xF0) {
        stream.advance(stream.variable());
      } else if (status >= 0x80) {
        final a = stream.octet();
        final command = status & 0xF0;
        final b = command == 0xC0 || command == 0xD0 ? 0 : stream.octet();
        if (status & 0x0F == _drums) continue;
        if (command == 0x90 || command == 0x80) {
          events.add(MidiNote(tick, a, command == 0x90 && b > 0));
        } else if (command == 0xB0 && a == 64) {
          events.add(MidiPedal(tick, b >= 64));
        }
      } else {
        throw const FormatException('événement MIDI sans statut');
      }
    }
    return events;
  }

  static MidiEvent? _meta(int tick, int type, _Stream data) => switch (type) {
    0x03 => MidiTitle(tick, data.text(data.remaining).trim()),
    0x51 when data.remaining == 3 => MidiTempo(tick, data.whole(3)),
    0x58 when data.remaining >= 2 => MidiTimeSignature(tick, data.octet(), 1 << data.octet()),
    _ => null,
  };
}

class _Stream {
  _Stream(this._octets);

  final List<int> _octets;
  int _i = 0;

  int get remaining => _octets.length - _i;
  int get see => _octets[_i];
  int octet() => _octets[_i++];
  void advance(int n) => _i += n;

  int whole(int size) {
    var v = 0;
    for (var i = 0; i < size; i++) {
      v = v << 8 | octet();
    }
    return v;
  }

  int variable() {
    var v = 0;
    int o;
    do {
      o = octet();
      v = v << 7 | o & 0x7F;
    } while (o >= 0x80);
    return v;
  }

  _Stream block(int size) {
    final end = _i + size;
    if (size < 0 || end > _octets.length) throw const FormatException('fichier MIDI coupé');
    final b = _Stream(_octets.sublist(_i, end));
    _i = end;
    return b;
  }

  String text(int size) => String.fromCharCodes(block(size)._octets);
}
