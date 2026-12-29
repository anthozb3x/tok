/// De petits fichiers écrits à la main, un cas à la fois. Deux divisions par noire.
const attributs =
    '<attributes><divisions>2</divisions><time><beats>4</beats><beat-type>4</beat-type></time></attributes>';
const silence4 = '<note><rest/><duration>4</duration></note>';
const petite = '<note><grace/><pitch><step>D</step><octave>4</octave></pitch></note>';

String partition(String mesures, {String entete = ''}) =>
    '<?xml version="1.0"?><score-partwise>$entete<part id="P1">$mesures</part></score-partwise>';

String mesure(String corps) => '<measure>$corps</measure>';

/// [hauteur] comme « C4 » ou « F#4 ».
String note(String hauteur, int duree, [String balise = '', int? portee]) {
  final diese = hauteur.contains('#');
  return '<note>${balise.isEmpty ? '' : '<$balise/>'}<pitch><step>${hauteur[0]}</step>'
      '${diese ? '<alter>1</alter>' : ''}<octave>${hauteur[hauteur.length - 1]}</octave></pitch>'
      '<duration>$duree</duration>${portee == null ? '' : '<staff>$portee</staff>'}</note>';
}

String pedale(String type) =>
    '<direction><direction-type><pedal type="$type"/></direction-type></direction>';

/// 96 ticks par noire.
List<int> midi(List<List<int>> pistes) => [
  ...'MThd'.codeUnits,
  ...[0, 0, 0, 6, 0, 1, 0, pistes.length, 0, 96],
  for (final p in pistes) ...[
    ...'MTrk'.codeUnits,
    ...[0, 0, 0, p.length + 4],
    ...p,
    ...[0, 0xFF, 0x2F, 0],
  ],
];

List<int> on(int attente, int midi) => [attente, 0x90, midi, 80];
List<int> off(int attente, int midi) => [attente, 0x80, midi, 0];
