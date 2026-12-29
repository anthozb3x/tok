import 'package:meta/meta.dart';

import '../jeu/valeurs_jeu.dart';
import '../partition/morceau.dart';
import '../partition/valeurs.dart';

/// Ce que font les mains et le pied sur un clavier, à une heure donnée.
@immutable
sealed class Geste {
  const Geste(this.heure);
  final Duration heure;
}

/// Une touche enfoncée ou relâchée.
final class NoteJouee extends Geste {
  const NoteJouee(super.heure, this.hauteur, this.force, {required this.enfoncee});

  const NoteJouee.relachee(Duration heure, Hauteur hauteur)
    : this(heure, hauteur, Force.moyenne, enfoncee: false);

  final Hauteur hauteur;
  final Force force;
  final bool enfoncee;
}

final class PedaleJouee extends Geste {
  const PedaleJouee(super.heure, {required this.enfoncee});
  final bool enfoncee;
}

/// D'où viennent les notes : clavier MIDI, clavier du PC, souris ou partie enregistrée.
abstract interface class SourceNotes {
  Stream<Geste> get gestes;
}

/// Une source que l'utilisateur peut couper dans les réglages, comme le clavier du PC.
abstract interface class SourceCoupable implements SourceNotes {
  set actif(bool actif);
}

/// Un clavier branché à l'ordinateur.
@immutable
class ClavierMidi {
  const ClavierMidi(this.id, this.nom);
  final String id;
  final String nom;

  @override
  bool operator ==(Object other) => other is ClavierMidi && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

@immutable
sealed class EvenementMateriel {
  const EvenementMateriel(this.clavier);
  final ClavierMidi clavier;
}

/// Tok écoute ce clavier.
final class ClavierBranche extends EvenementMateriel {
  const ClavierBranche(super.clavier);
}

/// Le clavier écouté n'est plus là.
final class ClavierDebranche extends EvenementMateriel {
  const ClavierDebranche(super.clavier);
}

/// Les claviers MIDI de l'ordinateur. Un seul est écouté à la fois.
abstract interface class PriseMidi implements SourceNotes {
  List<ClavierMidi> get claviers;
  ClavierMidi? get actif;
  Stream<EvenementMateriel> get evenements;

  /// Commence à surveiller les claviers. [prefere] est l'`id` du dernier choisi.
  Future<void> ouvrir({String? prefere});
  Future<void> choisir(ClavierMidi clavier);
  Future<void> fermer();
}

/// Les touches d'un vrai clavier, de la plus grave à la plus aiguë.
@immutable
class EtendueClavier {
  EtendueClavier(this.grave, this.aigue) {
    if (aigue.midi - grave.midi < minimum) throw ArgumentError('clavier trop petit');
  }

  const EtendueClavier._(this.grave, this.aigue);

  /// 61 touches, du do grave au do aigu.
  static const complete = EtendueClavier._(Hauteur.doGrave, Hauteur.doAigu);

  /// Un clavier a au moins deux octaves.
  static const minimum = 24;

  final Hauteur grave;
  final Hauteur aigue;

  int get touches => aigue.midi - grave.midi + 1;

  /// Combien de ces notes demandent une touche que ce clavier n'a pas.
  int manquantes(Iterable<Note> notes) => notes.where((n) => !comprend(n.hauteur)).length;

  bool comprend(Hauteur h) => h.midi >= grave.midi && h.midi <= aigue.midi;

  @override
  bool operator ==(Object other) =>
      other is EtendueClavier && other.grave == grave && other.aigue == aigue;
  @override
  int get hashCode => Object.hash(grave, aigue);
}
