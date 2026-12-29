import 'dart:convert';
import 'dart:io';

import 'package:tok_domaine/tok_domaine.dart';

class HorlogeFausse implements Horloge {
  @override
  Duration maintenant = const Duration(hours: 3);

  void avancer(int ms) => maintenant += Duration(milliseconds: ms);
}

/// L'Ode à la joie, telle que l'atelier l'a préparée.
Morceau lireOde() {
  final json = jsonDecode(
    File('../../app/assets/morceaux/ode-a-la-joie/morceau.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  Iterable<Map<String, dynamic>> liste(String cle) =>
      (json[cle] as List<dynamic>).cast<Map<String, dynamic>>();
  return Morceau(
    titre: 'Ode à la joie',
    compositeur: '',
    tempo: Tempo(json['tempo'] as num),
    mesures: [
      for (final m in liste('mesures'))
        Mesure(
          numero: m['numero'] as int,
          debut: Beat(m['debut'] as num),
          duree: Beat(m['duree'] as num),
        ),
    ],
    notes: [
      for (final n in liste('notes'))
        Note(
          id: IdNote(n['id'] as String),
          hauteur: Hauteur(n['midi'] as int),
          main: Main.values.byName(n['main'] as String),
          mesure: n['mesure'] as int,
          debut: Beat(n['debut'] as num),
          duree: Beat(n['duree'] as num),
        ),
    ],
  );
}

Morceau petitMorceau(List<Note> notes, {int mesures = 1, double tempo = 60}) => Morceau(
  titre: 'Essai',
  compositeur: '',
  tempo: Tempo(tempo),
  mesures: [
    for (var i = 0; i < mesures; i++) Mesure(numero: i + 1, debut: Beat(i * 4), duree: Beat(4)),
  ],
  notes: notes,
);

Note note(
  String id,
  int midi,
  double debut, {
  double duree = 1,
  Main main = Main.droite,
  bool petite = false,
  double? resonance,
}) => Note(
  id: IdNote(id),
  hauteur: Hauteur(midi),
  main: main,
  mesure: debut ~/ 4 + 1,
  debut: Beat(debut),
  duree: Beat(duree),
  resonance: resonance == null ? null : Beat(resonance),
  petite: petite,
);

/// Une touche jouée, en millisecondes après le départ de la séance.
typedef Touche = (int ms, int midi);

/// Une séance et tout ce qu'elle a dit.
class Partie {
  Partie(this.morceau, Demande demande) {
    seance = Seance(morceau, demande, horloge);
    journal.addAll(seance.demarrer());
  }

  final Morceau morceau;
  final horloge = HorlogeFausse();
  final journal = <EvenementJeu>[];
  late final Seance seance;
  int _ms = 0;

  List<T> dits<T extends EvenementJeu>() => journal.whereType<T>().toList();
  Resultat? get resultat => dits<SeanceFinie>().single.resultat;

  /// Laisse passer le temps, image par image.
  void attendre(int ms) {
    for (var reste = ms; reste > 0; reste -= 16) {
      horloge.avancer(reste < 16 ? reste : 16);
      journal.addAll(seance.avancer());
    }
    _ms += ms;
  }

  void jouer(int midi, [Force force = Force.moyenne]) =>
      journal.addAll(seance.jouer(Hauteur(midi), force));

  /// Rejoue une partie enregistrée, puis laisse finir.
  void rejouer(List<Touche> touches, {int fin = 5000}) {
    for (final (ms, midi) in touches) {
      attendre(ms - _ms);
      jouer(midi);
    }
    attendre(fin);
  }

  /// La partie parfaite d'une prise : chaque note à son heure, décompte compris.
  List<Touche> partieParfaite({int retard = 0}) {
    final d = seance.demande;
    final tempo = d.vitesse.de(morceau.tempo);
    final depart = d.passage.debut.valeur - (d.decompte ? 4 : 0);
    return [
      for (final n in morceau.notesDe(d.passage))
        if (d.mains.comprend(n.main))
          (tempo.duree(Beat(n.debut.valeur - depart)).inMilliseconds + retard, n.hauteur.midi),
    ];
  }
}
