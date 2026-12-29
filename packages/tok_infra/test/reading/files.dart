/// De petits fichiers écrits à la main, un cas à la fois. Deux divisions par noire.
const attributes =
    '<attributes><divisions>2</divisions><time><beats>4</beats><beat-type>4</beat-type></time></attributes>';
const rest4 = '<note><rest/><duration>4</duration></note>';
const grace = '<note><grace/><pitch><step>D</step><octave>4</octave></pitch></note>';

String sheet(String measures, {String header = ''}) =>
    '<?xml version="1.0"?><score-partwise>$header<part id="P1">$measures</part></score-partwise>';

String measure(String body) => '<measure>$body</measure>';

/// [hauteur] comme « C4 » ou « F#4 ».
String note(String pitch, int duration, [String tag = '', int? staff]) {
  final sharp = pitch.contains('#');
  return '<note>${tag.isEmpty ? '' : '<$tag/>'}<pitch><step>${pitch[0]}</step>'
      '${sharp ? '<alter>1</alter>' : ''}<octave>${pitch[pitch.length - 1]}</octave></pitch>'
      '<duration>$duration</duration>${staff == null ? '' : '<staff>$staff</staff>'}</note>';
}

String pedal(String type) =>
    '<direction><direction-type><pedal type="$type"/></direction-type></direction>';

/// 96 ticks par noire.
List<int> midi(List<List<int>> tracks) => [
  ...'MThd'.codeUnits,
  ...[0, 0, 0, 6, 0, 1, 0, tracks.length, 0, 96],
  for (final p in tracks) ...[
    ...'MTrk'.codeUnits,
    ...[0, 0, 0, p.length + 4],
    ...p,
    ...[0, 0xFF, 0x2F, 0],
  ],
];

List<int> on(int waiting, int midi) => [waiting, 0x90, midi, 80];
List<int> off(int waiting, int midi) => [waiting, 0x80, midi, 0];
