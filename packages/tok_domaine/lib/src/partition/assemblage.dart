import 'package:meta/meta.dart';

import 'import.dart';
import 'morceau.dart';
import 'valeurs.dart';

/// Une note telle qu'elle est écrite dans le fichier, avant toute règle.
@immutable
class NoteLue {
  const NoteLue({
    required this.id,
    required this.midi,
    required this.main,
    required this.mesure,
    required this.debut,
    required this.duree,
    this.petite = false,
    this.commenceLiaison = false,
    this.finitLiaison = false,
  });

  final String id;
  final int midi;
  final Main main;
  final int mesure;
  final double debut;
  final double duree;
  final bool petite;
  final bool commenceLiaison;
  final bool finitLiaison;
}

typedef Pedale = ({double debut, double fin});

/// Ce qu'un lecteur a trouvé dans un fichier.
@immutable
class PartitionLue {
  const PartitionLue({
    required this.titre,
    required this.compositeur,
    required this.tempo,
    required this.mesures,
    required this.notes,
    this.pedales = const [],
  });

  final String titre;
  final String compositeur;
  final Tempo tempo;
  final List<Mesure> mesures;
  final List<NoteLue> notes;
  final List<Pedale> pedales;
}

/// La durée donnée à une petite note.
const dureePetiteNote = 0.125;

/// Applique les règles de la partition : liaisons, petites notes et pédale.
ResultatImport assembler(PartitionLue lue) {
  if (lue.notes.isEmpty) return const EchecImport(RaisonEchec.sansNote);
  final notes = [for (final n in _lier(_placerPetites(lue.notes))) _resonner(n, lue.pedales)]
    ..sort(_ordre);
  return ImportReussi(
    Morceau(
      titre: lue.titre,
      compositeur: lue.compositeur,
      tempo: lue.tempo,
      mesures: lue.mesures,
      notes: notes,
    ),
  );
}

int _ordre(Note a, Note b) {
  final temps = a.debut.valeur.compareTo(b.debut.valeur);
  return temps != 0 ? temps : a.hauteur.midi.compareTo(b.hauteur.midi);
}

/// Les petites notes arrivent avec l'heure de la note qu'elles précèdent : elles
/// s'alignent juste avant elle, dans l'ordre d'écriture.
List<NoteLue> _placerPetites(List<NoteLue> notes) {
  final groupes = <(Main, double), int>{};
  for (final n in notes.where((n) => n.petite)) {
    groupes.update((n.main, n.debut), (v) => v + 1, ifAbsent: () => 1);
  }
  return [
    for (final n in notes)
      if (!n.petite)
        n
      else
        NoteLue(
          id: n.id,
          midi: n.midi,
          main: n.main,
          mesure: n.mesure,
          debut: _reculer(n.debut, groupes.update((n.main, n.debut), (v) => v - 1) + 1),
          duree: dureePetiteNote,
          petite: true,
        ),
  ];
}

double _reculer(double debut, int rang) {
  final recule = debut - rang * dureePetiteNote;
  return recule < 0 ? 0 : recule;
}

List<Note> _lier(List<NoteLue> lues) {
  final triees = [...lues]..sort((a, b) => a.debut.compareTo(b.debut));
  final ouvertes = <(Main, int), Note>{};
  final finies = <Note>[];
  for (final lue in triees) {
    final cle = (lue.main, lue.midi);
    var note = Note(
      id: IdNote(lue.id),
      hauteur: Hauteur(lue.midi),
      main: lue.main,
      mesure: lue.mesure,
      debut: Beat(lue.debut),
      duree: Beat(lue.duree),
      petite: lue.petite,
    );
    final precedente = lue.finitLiaison ? ouvertes[cle] : null;
    if (precedente != null && precedente.fin.egale(note.debut)) {
      ouvertes.remove(cle);
      note = precedente.copie(
        duree: precedente.duree + note.duree,
        liees: [...precedente.liees, note.id],
      );
    }
    if (lue.commenceLiaison) {
      final oubliee = ouvertes[cle];
      if (oubliee != null) finies.add(oubliee);
      ouvertes[cle] = note;
    } else {
      finies.add(note);
    }
  }
  return [...finies, ...ouvertes.values];
}

/// Une note qui finit pendant la pédale sonne jusqu'à ce qu'on la lâche.
Note _resonner(Note note, List<Pedale> pedales) {
  for (final p in pedales) {
    final fin = note.fin.valeur;
    if (fin < p.debut || fin >= p.fin || note.debut.valeur >= p.fin) continue;
    return note.copie(resonance: Beat(p.fin) - note.debut);
  }
  return note;
}
