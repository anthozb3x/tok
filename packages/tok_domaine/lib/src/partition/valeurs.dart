/// Un moment ou une durée, en noires depuis le début du morceau.
extension type const Beat._(double valeur) {
  factory Beat(num valeur) {
    if (!valeur.isFinite || valeur < 0) throw ArgumentError.value(valeur, 'beat');
    return Beat._(valeur.toDouble());
  }

  static const zero = Beat._(0);
  static const demi = Beat._(0.5);
  static const un = Beat._(1);
  static const deux = Beat._(2);
  static const quatre = Beat._(4);

  /// Deux moments plus proches que ça sont le même.
  static const ecartNul = 0.001;

  Beat operator +(Beat autre) => Beat._(valeur + autre.valeur);

  /// Jamais avant le début du morceau.
  Beat operator -(Beat autre) => Beat._(valeur < autre.valeur ? 0 : valeur - autre.valeur);
  bool operator <(Beat autre) => valeur < autre.valeur;
  bool operator >(Beat autre) => valeur > autre.valeur;
  bool operator <=(Beat autre) => valeur <= autre.valeur;
  bool operator >=(Beat autre) => valeur >= autre.valeur;
  bool egale(Beat autre) => (valeur - autre.valeur).abs() < ecartNul;
}

/// L'écriture du nom des notes.
enum NomDesNotes { francais, anglais, aucun }

/// Une hauteur, en numéro MIDI : le do central est 60.
extension type const Hauteur._(int midi) {
  factory Hauteur(int midi) =>
      midi < 0 || midi > 127 ? throw RangeError.range(midi, 0, 127, 'hauteur') : Hauteur._(midi);

  static const doCentral = Hauteur._(60);
  static const doGrave = Hauteur._(36);
  static const doAigu = Hauteur._(96);

  static const _francais = 'do do♯ ré ré♯ mi fa fa♯ sol sol♯ la la♯ si';
  static const _anglais = 'C C♯ D D♯ E F F♯ G G♯ A A♯ B';

  String nom([NomDesNotes noms = NomDesNotes.francais]) => switch (noms) {
    NomDesNotes.francais => _francais.split(' ')[midi % 12],
    NomDesNotes.anglais => _anglais.split(' ')[midi % 12],
    NomDesNotes.aucun => '',
  };
}

/// Une vitesse, en noires par minute.
extension type const Tempo._(double parMinute) {
  factory Tempo(num parMinute) {
    if (!parMinute.isFinite || parMinute <= 0 || parMinute > 1000) {
      throw ArgumentError.value(parMinute, 'tempo');
    }
    return Tempo._(parMinute.toDouble());
  }

  static const parDefautPartition = Tempo._(100);
  static const parDefautMidi = Tempo._(120);

  Duration duree(Beat beats) => Duration(microseconds: (beats.valeur * 60e6 / parMinute).round());

  Beat beats(Duration duree) => Beat(duree.inMicroseconds * parMinute / 60e6);

  Tempo fois(double facteur) => Tempo(parMinute * facteur);
}

/// L'identifiant d'une note, le même dans la partition, le morceau et les dessins.
extension type const IdNote._(String valeur) {
  factory IdNote(String valeur) =>
      valeur.isEmpty ? throw ArgumentError('id de note vide') : IdNote._(valeur);
}

enum Main { droite, gauche }
