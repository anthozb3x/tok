import 'dart:math';

import 'package:tok_domaine/tok_domaine.dart';

import 'fichier_midi.dart';

typedef _NoteBrute = ({int midi, double debut, double fin});

/// Les débuts et les fins s'arrondissent au 1/24 de noire : assez fin pour les triolets.
const _grille = 24;

/// Lit un fichier MIDI. Il n'a pas de partition, seulement des notes.
PartitionLue lireMidi(List<int> octets, String titreParDefaut) {
  final fichier = FichierMidi.lire(octets);
  double beat(int tick) => (tick / fichier.ticksParNoire * _grille).round() / _grille;
  final evenements = [for (final p in fichier.pistes) ...p]
    ..sort((a, b) => a.tick.compareTo(b.tick));

  final pistes = [for (final p in fichier.pistes) _notes(p, beat)]
      .where((p) => p.isNotEmpty)
      .toList();
  final parMain = _separer(pistes);
  final fin = parMain.fold(0.0, (m, n) => max(m, n.$2.fin));
  final mesures = _mesures(evenements.whereType<ChiffrageMidi>(), beat, fin);

  final tempo = evenements.whereType<TempoMidi>().firstOrNull;
  final titre = fichier.pistes.firstOrNull?.whereType<TitreMidi>().firstOrNull?.texte ?? '';
  return PartitionLue(
    titre: titre.isEmpty ? titreParDefaut : titre,
    compositeur: '',
    tempo: tempo == null || tempo.microsecondesParNoire == 0
        ? Tempo.parDefautMidi
        : Tempo(60e6 / tempo.microsecondesParNoire),
    mesures: mesures,
    notes: [
      for (final (i, (main, n)) in parMain.indexed)
        NoteLue(
          id: 'n${i + 1}',
          midi: n.midi,
          main: main,
          mesure: mesures.lastWhere((m) => m.debut.valeur <= n.debut).numero,
          debut: n.debut,
          duree: n.fin - n.debut,
        ),
    ],
    pedales: _pedales(evenements.whereType<PedaleMidi>(), beat, fin),
  );
}

List<_NoteBrute> _notes(List<EvenementMidi> piste, double Function(int) beat) {
  final ouvertes = <int, double>{};
  final notes = <_NoteBrute>[];
  void fermer(int midi, double heure) {
    final debut = ouvertes.remove(midi);
    if (debut == null) return;
    notes.add((midi: midi, debut: debut, fin: max(heure, debut + 1 / _grille)));
  }

  for (final e in piste.whereType<NoteMidi>()) {
    fermer(e.midi, beat(e.tick));
    if (e.enfoncee) ouvertes[e.midi] = beat(e.tick);
  }
  final fin = piste.isEmpty ? 0.0 : beat(piste.last.tick);
  ouvertes.keys.toList().forEach((m) => fermer(m, fin));
  return notes;
}

/// La piste la plus aiguë est la main droite. Seule, une piste se coupe au do central.
List<(Main, _NoteBrute)> _separer(List<List<_NoteBrute>> pistes) {
  double moyenne(List<_NoteBrute> p) => p.fold(0, (s, n) => s + n.midi) / p.length;
  final aigue = pistes.isEmpty ? null : pistes.reduce((a, b) => moyenne(b) > moyenne(a) ? b : a);
  final notes = [
    for (final p in pistes)
      for (final n in p)
        (
          (pistes.length == 1 ? n.midi >= Hauteur.doCentral.midi : p == aigue)
              ? Main.droite
              : Main.gauche,
          n,
        ),
  ];
  return notes..sort((a, b) {
    final temps = a.$2.debut.compareTo(b.$2.debut);
    return temps != 0 ? temps : a.$2.midi.compareTo(b.$2.midi);
  });
}

List<Mesure> _mesures(Iterable<ChiffrageMidi> chiffrages, double Function(int) beat, double fin) {
  final mesures = <Mesure>[];
  final suite = chiffrages.toList();
  var debut = 0.0;
  var (temps, unite) = (4, 4);
  while (debut < fin || mesures.isEmpty) {
    while (suite.isNotEmpty && beat(suite.first.tick) <= debut + Beat.ecartNul) {
      final c = suite.removeAt(0);
      if (c.temps > 0) (temps, unite) = (c.temps, c.unite);
    }
    final mesure = Mesure(
      numero: mesures.length + 1,
      debut: Beat(debut),
      duree: Beat(temps * 4 / unite),
      temps: temps,
      unite: unite,
    );
    mesures.add(mesure);
    debut = mesure.fin.valeur;
  }
  return mesures;
}

List<Pedale> _pedales(Iterable<PedaleMidi> suite, double Function(int) beat, double fin) {
  final pedales = <Pedale>[];
  double? debut;
  for (final e in suite) {
    if (e.enfoncee) {
      debut ??= beat(e.tick);
    } else if (debut != null) {
      pedales.add((debut: debut, fin: beat(e.tick)));
      debut = null;
    }
  }
  if (debut != null) pedales.add((debut: debut, fin: fin));
  return pedales;
}
