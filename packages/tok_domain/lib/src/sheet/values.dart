/// Un moment ou une durée, en noires depuis le début du morceau.
extension type const Beat._(double value) {
  factory Beat(num value) {
    if (!value.isFinite || value < 0) throw ArgumentError.value(value, 'beat');
    return Beat._(value.toDouble());
  }

  static const zero = Beat._(0);
  static const half = Beat._(0.5);
  static const one = Beat._(1);
  static const two = Beat._(2);
  static const four = Beat._(4);

  /// Deux moments plus proches que ça sont le même.
  static const noGap = 0.001;

  Beat operator +(Beat other) => Beat._(value + other.value);

  /// Jamais avant le début du morceau.
  Beat operator -(Beat other) => Beat._(value < other.value ? 0 : value - other.value);
  bool operator <(Beat other) => value < other.value;
  bool operator >(Beat other) => value > other.value;
  bool operator <=(Beat other) => value <= other.value;
  bool operator >=(Beat other) => value >= other.value;
  bool equal(Beat other) => (value - other.value).abs() < noGap;
}

/// L'écriture du nom des notes.
enum NoteNames { french, english, none }

/// Une hauteur, en numéro MIDI : le do central est 60.
extension type const Pitch._(int midi) {
  factory Pitch(int midi) =>
      midi < 0 || midi > 127 ? throw RangeError.range(midi, 0, 127, 'hauteur') : Pitch._(midi);

  static const middleC = Pitch._(60);
  static const lowC = Pitch._(36);
  static const highC = Pitch._(96);

  static const _french = 'do do♯ ré ré♯ mi fa fa♯ sol sol♯ la la♯ si';
  static const _english = 'C C♯ D D♯ E F F♯ G G♯ A A♯ B';

  String name([NoteNames names = NoteNames.french]) => switch (names) {
    NoteNames.french => _french.split(' ')[midi % 12],
    NoteNames.english => _english.split(' ')[midi % 12],
    NoteNames.none => '',
  };
}

/// Une vitesse, en noires par minute.
extension type const Tempo._(double perMinute) {
  factory Tempo(num perMinute) {
    if (!perMinute.isFinite || perMinute <= 0 || perMinute > 1000) {
      throw ArgumentError.value(perMinute, 'tempo');
    }
    return Tempo._(perMinute.toDouble());
  }

  static const sheetDefault = Tempo._(100);
  static const midiDefault = Tempo._(120);

  Duration duration(Beat beats) => Duration(microseconds: (beats.value * 60e6 / perMinute).round());

  Beat beats(Duration duration) => Beat(duration.inMicroseconds * perMinute / 60e6);

  Tempo times(double factor) => Tempo(perMinute * factor);
}

/// L'identifiant d'une note, le même dans la partition, le morceau et les dessins.
extension type const NoteId._(String value) {
  factory NoteId(String value) =>
      value.isEmpty ? throw ArgumentError('id de note vide') : NoteId._(value);
}

enum Hand { right, left }
