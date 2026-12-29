import 'package:meta/meta.dart';

import '../jeu/valeurs_jeu.dart';
import '../materiel/gestes.dart';
import '../partition/valeurs.dart';

/// Les préférences de l'utilisateur.
@immutable
class Reglages {
  const Reglages({
    this.clavier,
    this.etendue = EtendueClavier.complete,
    this.clavierDuPc = true,
    this.sonDeTok = true,
    this.volume = 0.7,
    this.metronome = false,
    this.sortie,
    this.noms = NomDesNotes.francais,
    this.tempoDeDepart = Vitesse.depart,
    this.decompte = true,
    this.attendre = true,
    this.priseAuTempo = false,
    this.moinsDAnimations,
    this.accueilVu = false,
    this.chercherMisesAJour = true,
  });

  /// L'`id` du clavier MIDI choisi.
  final String? clavier;
  final EtendueClavier etendue;
  final bool clavierDuPc;

  /// Faux : le piano de l'utilisateur fait déjà le son.
  final bool sonDeTok;
  final double volume;
  final bool metronome;

  /// Le nom de la sortie audio, ou `null` pour celle du système.
  final String? sortie;
  final NomDesNotes noms;
  final Vitesse tempoDeDepart;
  final bool decompte;
  final bool attendre;

  /// Une prise n'attend pas : chaque note se joue à son heure.
  final bool priseAuTempo;

  /// `null` tant que l'utilisateur n'a rien choisi : on suit le système.
  final bool? moinsDAnimations;
  final bool accueilVu;

  /// Demander à GitHub, au lancement, s'il existe une version plus récente.
  final bool chercherMisesAJour;

  /// La sortie audio d'après, puis celle du système.
  Reglages sortieSuivante(List<String> sorties) {
    final rang = sortie == null ? 0 : sorties.indexOf(sortie!) + 1;
    return copie(sortie: () => sorties.elementAtOrNull(rang));
  }

  Reglages copie({
    String? clavier,
    EtendueClavier? etendue,
    bool? clavierDuPc,
    bool? sonDeTok,
    double? volume,
    bool? metronome,
    String? Function()? sortie,
    NomDesNotes? noms,
    Vitesse? tempoDeDepart,
    bool? decompte,
    bool? attendre,
    bool? priseAuTempo,
    bool? moinsDAnimations,
    bool? accueilVu,
    bool? chercherMisesAJour,
  }) => Reglages(
    clavier: clavier ?? this.clavier,
    etendue: etendue ?? this.etendue,
    clavierDuPc: clavierDuPc ?? this.clavierDuPc,
    sonDeTok: sonDeTok ?? this.sonDeTok,
    volume: volume ?? this.volume,
    metronome: metronome ?? this.metronome,
    sortie: sortie == null ? this.sortie : sortie(),
    noms: noms ?? this.noms,
    tempoDeDepart: tempoDeDepart ?? this.tempoDeDepart,
    decompte: decompte ?? this.decompte,
    attendre: attendre ?? this.attendre,
    priseAuTempo: priseAuTempo ?? this.priseAuTempo,
    moinsDAnimations: moinsDAnimations ?? this.moinsDAnimations,
    accueilVu: accueilVu ?? this.accueilVu,
    chercherMisesAJour: chercherMisesAJour ?? this.chercherMisesAJour,
  );
}

/// Garde les préférences d'une fois à l'autre.
abstract interface class DepotReglages {
  /// Les réglages gardés, ou ceux de départ si rien n'est lisible.
  Future<Reglages> lire();
  Future<void> garder(Reglages reglages);
}
