import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tok_domaine/tok_domaine.dart';
import 'package:tok_infra/tok_infra.dart';

import 'fichiers.dart';

const lecteur = LecteurFichiers();

Morceau lireXml(String corps, {String nom = 'essai.musicxml'}) =>
    (lecteur.lire(utf8.encode(corps), nom) as ImportReussi).morceau;

Morceau lireMid(List<int> octets) => (lecteur.lire(octets, 'essai.mid') as ImportReussi).morceau;

RaisonEchec echec(List<int> octets, String nom) =>
    (lecteur.lire(octets, nom) as EchecImport).raison;

List<(int, double, double)> notes(Morceau m) => [
  for (final n in m.notes) (n.hauteur.midi, n.debut.valeur, n.duree.valeur),
];

void main() {
  final ode = File('../../morceaux/ode-a-la-joie/source.musicxml').readAsBytesSync();

  test('PAR-01 un MusicXML donne le titre, le compositeur, le tempo, les mesures et les notes', () {
    final m = lireXml(
      partition(
        mesure(
          '$attributs<direction><sound tempo="72"/></direction>${note('C4', 2)}${note('F#4', 6)}',
        ),
        entete:
            '<work><work-title>Valse</work-title></work><identification>'
            '<creator type="composer">Moi</creator></identification>',
      ),
    );
    expect((m.titre, m.compositeur, m.tempo.parMinute), ('Valse', 'Moi', 72));
    expect(m.mesures.single.duree.valeur, 4);
    expect(notes(m), [(60, 0, 1), (66, 1, 3)]);
    expect(m.notes.first.mesure, 1);
    // Le tempo peut aussi être une indication de métronome.
    final croche = lireXml(
      partition(
        mesure(
          '$attributs<direction><direction-type><metronome><beat-unit>half</beat-unit>'
          '<per-minute>60</per-minute></metronome></direction-type></direction>${note('C4', 8)}',
        ),
      ),
    );
    expect(croche.tempo.parMinute, 120);
    expect(croche.titre, 'essai');
  });

  test('PAR-02 retours, avances, accords, voix et divisions donnent les bons débuts', () {
    final m = lireXml(
      partition(
        mesure(
              '$attributs${note('C5', 4)}${note('E5', 4, 'chord')}${note('D5', 4)}'
              '<backup><duration>8</duration></backup>'
              '<forward><duration>2</duration></forward>${note('G4', 2)}',
            ) +
            mesure(
              '<attributes><divisions>4</divisions></attributes>${note('C5', 4)}$silence4${note('D5', 8)}',
            ),
      ),
    );
    expect(notes(m), [(72, 0, 2), (76, 0, 2), (67, 1, 1), (74, 2, 2), (72, 4, 1), (74, 6, 2)]);
  });

  test('PAR-03 les notes liées du fichier se rejoignent', () {
    final m = lireXml(
      partition(
        mesure('$attributs${note('C4', 8, 'tie type="start"')}') +
            mesure('${note('C4', 4, 'tie type="stop"')}${note('D4', 4)}'),
      ),
    );
    expect(notes(m), [(60, 0, 6), (62, 6, 2)]);
    expect(m.notes.first.liees, hasLength(1));
  });

  test('PAR-04 la portée ou la partie donne la main', () {
    final portees = lireXml(
      partition(
        mesure(
          '$attributs${note('C5', 8, '', 1)}<backup><duration>8</duration></backup>${note('C3', 8, '', 2)}',
        ),
      ),
    );
    expect(portees.notes.map((n) => (n.hauteur.midi, n.main)), [
      (48, Main.gauche),
      (72, Main.droite),
    ]);
    final parties = lireXml(
      '<score-partwise><part id="A">${mesure('$attributs${note('C5', 8)}')}</part>'
      '<part id="B">${mesure('$attributs${note('C3', 8)}')}</part></score-partwise>',
    );
    expect(parties.notes.map((n) => n.main), [Main.gauche, Main.droite]);
  });

  test('PAR-05 une petite note est marquée et ne décale rien', () {
    final m = lireXml(partition(mesure('$attributs${note('C4', 4)}$petite${note('E4', 4)}')));
    expect(m.notes.map((n) => (n.petite, n.debut.valeur)), [(false, 0), (true, 1.875), (false, 2)]);
  });

  test('PAR-06 la pédale écrite allonge la résonance', () {
    final m = lireXml(
      partition(
        mesure(
          '$attributs${pedale('start')}${note('C4', 2)}${note('D4', 2)}${pedale('stop')}${note('E4', 4)}',
        ),
      ),
    );
    expect(m.notes.map((n) => (n.duree.valeur, n.resonance.valeur)), [(1, 2), (1, 1), (2, 2)]);
  });

  test('PAR-07 un .mxl donne la même chose que son contenu', () {
    final archive = Archive()
      ..addFile(
        ArchiveFile.string(
          'META-INF/container.xml',
          '<container><rootfiles><rootfile full-path="ode.xml"/></rootfiles></container>',
        ),
      )
      ..addFile(ArchiveFile.bytes('ode.xml', ode));
    final mxl = lecteur.lire(ZipEncoder().encode(archive), 'ode.mxl') as ImportReussi;
    final xml = lecteur.lire(ode, 'ode.musicxml') as ImportReussi;
    expect(notes(mxl.morceau), notes(xml.morceau));
  });

  test('PAR-08 un MIDI à deux pistes : la plus aiguë est la main droite', () {
    final m = lireMid(
      midi([
        [...on(0, 40), ...off(96, 40)],
        [...on(0, 72), ...off(95, 72), ...on(1, 74), ...off(96, 74)],
        // Le canal 10 est la batterie.
        [0, 0x99, 36, 90, 96, 0x89, 36, 0],
      ]),
    );
    expect(m.notes.map((n) => (n.hauteur.midi, n.main)), [
      (40, Main.gauche),
      (72, Main.droite),
      (74, Main.droite),
    ]);
  });

  test('PAR-08 une seule piste se coupe au do 60, et les débuts s’arrondissent', () {
    final m = lireMid(
      midi([
        [...on(1, 59), ...off(95, 59), ...on(33, 60), ...off(63, 60)],
      ]),
    );
    expect(m.notes.map((n) => n.main), [Main.gauche, Main.droite]);
    expect(m.notes.first.debut.valeur, 0);
    // 129 ticks sur 96 : 1,34 noire, soit 32/24.
    expect(m.notes.last.debut.valeur, closeTo(32 / 24, 1e-9));
  });

  test('PAR-08 le statut répété, la pédale et le chiffrage sont compris', () {
    final m = lireMid(
      midi([
        [
          ...[0, 0xFF, 0x58, 4, 3, 2, 24, 8],
          ...[0, 0xB0, 64, 127],
          ...[0, 0x90, 60, 80, 96, 60, 0],
          ...[0x81, 0x40, 0xB0, 64, 0],
          ...[0, 0x90, 62, 80, 96, 62, 0],
        ],
      ]),
    );
    expect(m.mesures.map((x) => (x.temps, x.duree.valeur)), [(3, 3), (3, 3)]);
    expect(m.notes.first.resonance.valeur, 3);
    expect(m.notes.last.mesure, 2);
  });

  test('PAR-09 sans tempo : 100 pour un MusicXML, 120 pour un MIDI', () {
    expect(lireXml(partition(mesure('$attributs${note('C4', 8)}'))).tempo.parMinute, 100);
    final muet = [...on(0, 60), ...off(96, 60)];
    expect(lireMid(midi([muet])).tempo.parMinute, 120);
    final lent = lireMid(
      midi([
        [0, 0xFF, 0x51, 3, 0x0F, 0x42, 0x40, ...muet],
      ]),
    );
    expect(lent.tempo.parMinute, 60);
  });

  test('PAR-11 un mauvais fichier donne une raison, jamais une exception', () {
    expect(echec([], 'a.musicxml'), RaisonEchec.vide);
    expect(echec(utf8.encode('bonjour'), 'a.musicxml'), RaisonEchec.illisible);
    expect(echec(utf8.encode('<html/>'), 'a.xml'), RaisonEchec.illisible);
    expect(echec(utf8.encode(partition(mesure(attributs))), 'a.musicxml'), RaisonEchec.sansNote);
    expect(echec([1, 2, 3], 'a.mxl'), RaisonEchec.illisible);
    expect(echec([1, 2, 3], 'a.mid'), RaisonEchec.illisible);
    expect(echec(midi([[]]), 'a.mid'), RaisonEchec.sansNote);
    expect(echec([1], 'a.pdf'), RaisonEchec.formatInconnu);
    // Un MIDI coupé n'importe où ne fait jamais tomber la lecture.
    final entier = midi([
      [...on(0, 60), ...off(96, 60)],
    ]);
    for (var i = 1; i < entier.length; i++) {
      expect(lecteur.lire(entier.sublist(0, i), 'a.mid'), isA<ResultatImport>());
    }
  });

  test('PAR-12 l’Ode à la joie a ses 81 notes, 16 mesures et 4 passages', () {
    final m = (lecteur.lire(ode, 'ode.musicxml') as ImportReussi).morceau;
    expect((m.titre, m.compositeur), ('Ode à la joie', 'Ludwig van Beethoven'));
    expect((m.notes.length, m.mesures.length, m.passages.length), (81, 16, 4));
    expect(m.tempo.parMinute, 100);
    int compter(Passage p, Main main) => m.notesDe(p).where((n) => n.main == main).length;
    expect([for (final p in m.passages) compter(p, Main.droite)], [15, 15, 17, 15]);
    expect([for (final p in m.passages) compter(p, Main.gauche)], [4, 5, 5, 5]);
  });

  test('PAR-13 deux lectures donnent les mêmes id, tous différents', () {
    final texte = partition(
      mesure('$attributs<note id="a"><rest/><duration>2</duration></note>${note('C4', 2)}') +
          mesure(
            '<note id="b"><pitch><step>C</step><octave>4</octave></pitch><duration>4</duration></note>'
            '<note id="b"><pitch><step>D</step><octave>4</octave></pitch><duration>4</duration></note>',
          ),
    );
    List<String> ids() => [for (final n in lireXml(texte).notes) n.id.valeur];
    expect(ids(), ids());
    expect(ids(), ['t1-1-2', 'b', 't1-2-2']);
    final fichier = midi([
      [...on(0, 60), ...off(96, 60), ...on(0, 62), ...off(96, 62)],
    ]);
    expect(lireMid(fichier).notes.map((n) => n.id.valeur), ['n1', 'n2']);
  });
}
