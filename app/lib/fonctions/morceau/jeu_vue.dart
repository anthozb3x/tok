import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../textes.dart';
import 'livre_vue.dart';
import 'morceau_etat.dart';
import 'morceau_view_model.dart';
import 'partition_du_passage.dart';

/// Écouter, apprendre et prise : la même vue, seul l'état change.
class VueDuJeu {
  VueDuJeu(this.pose, this.jeu, this.vm, {required this.noms, required this.plage});

  final MorceauPose pose;
  final EnJeu jeu;
  final MorceauViewModel vm;
  final NomDesNotes noms;

  /// Les touches du vrai clavier.
  final PlageDeTouches plage;

  /// Les notes que l'utilisateur joue, ou entend.
  late final _notes = [
    for (final n in pose.morceau.notesDe(pose.passage))
      if (pose.mains.comprend(n.main) && !n.petite) n,
  ];

  double get _tempo => pose.vitesse.de(pose.morceau.tempo).parMinute;

  EcranTok ecran({required double position}) =>
      jeu.mode == Mode.ecouter ? _ecoute() : _jeu(position);

  EcranTok _ecoute() => EcranTok(
    titre: 'Écoute du passage ${pose.numero}',
    entete: enteteDuMorceau(pose, vm),
    contenu: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 28,
      children: [
        CarteDuRuban(pose: pose, jeu: jeu),
        TitreEcran(
          'Écoute d’abord.',
          phrase:
              'Passage ${pose.numero}, ${pose.mains.texte.toLowerCase()}. '
              'Je joue, tu regardes les touches.',
        ),
      ],
    ),
    piano: PianoQuiMarche(pose: jeu.fini ? Pose.attend : Pose.marche, tempo: _tempo, taille: 300),
    etiquettes: [
      Etiquette(touche: 47, texte: 'Au livre', action: vm.auLivre),
      Etiquette(touche: 57, texte: 'Réécouter', action: vm.ecouter),
      Etiquette(touche: 71, texte: 'À toi de jouer', principale: true, action: vm.apprendre),
    ],
    clavier: ClavierDuJoueur(
      etats: {
        for (final n in jeu.courantes)
          if (jeu.tok.contains(n.hauteur)) n.hauteur.midi: EtatTouche.aJouer,
      },
      enfoncees: _tok,
      noms: _nommer(plage.nombre <= 36 ? _notes.map((n) => n.hauteur.midi) : const []),
    ),
    coin: [?_signaler],
    raccourcis: _raccourcis(vm.auLivre),
  );

  EcranTok _jeu(double position) {
    final zoom = PlageDeTouches.autour(_notes.map((n) => n.hauteur.midi), dans: plage);
    return EcranTok(
      titre: '${jeu.mode == Mode.prise ? 'Prise' : 'Apprendre'}, passage ${pose.numero}',
      entete: enteteDuMorceau(pose, vm),
      contenu: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          CarteDuRuban(pose: pose, jeu: jeu),
          Semantics(liveRegion: true, child: TexteTok(_consigne, ecriture: Ecriture.fort)),
        ],
      ),
      coin: [
        BoutonTok('Au livre', style: StyleBouton.plein, action: vm.auLivre),
        BoutonTok('Pause', style: StyleBouton.clair, action: vm.pause),
        ?_signaler,
      ],
      couloir: CouloirDeNotes(plage: zoom, notes: _couloir(position).toList()),
      piano: PianoQuiMarche(pose: _pose, tempo: _tempo, taille: 320),
      clavier: ClavierDuJoueur(
        zoom: zoom,
        etats: {
          for (final n in jeu.courantes) n.hauteur.midi: EtatTouche.aJouer,
          for (final h in jeu.fausses) h.midi: EtatTouche.fausse,
        },
        enfoncees: _tok,
        noms: _nommer([for (var m = zoom.premiere; m <= zoom.derniere; m++) m]),
      ),
      raccourcis: _raccourcis(vm.pause),
    );
  }

  /// La partition se trompe parfois plus que le joueur. Un fichier MIDI ne se corrige pas.
  Widget? get _signaler => pose.pupitre.ouvert.corrigible && !jeu.fini
      ? BoutonTok('Cette note est fausse', action: vm.signaler)
      : null;

  /// Une ligne sous la partition : le décompte, puis ce qu'il faut chercher.
  String get _consigne {
    final decompte = jeu.decompte;
    final indice = jeu.indice;
    if (decompte != null) return '$decompte';
    if (indice == null) return pose.message ?? '';
    if (indice.isEmpty) return 'Rien à jouer là.';
    return 'Cherche ${enumerer(indice.map((h) => nomParle(h, noms)).toSet())}.';
  }

  Pose get _pose => jeu.fausses.isNotEmpty
      ? Pose.rate
      : jeu.decompte != null
      ? Pose.attend
      : jeu.mode == Mode.prise
      ? Pose.court
      : Pose.marche;

  Set<int> get _tok => {for (final h in jeu.tok) h.midi};

  Map<ShortcutActivator, VoidCallback> _raccourcis(VoidCallback echap) => {
    const SingleActivator(LogicalKeyboardKey.escape): echap,
  };

  /// Les noires n'ont un nom que si elles sont à jouer : la place manque.
  Map<int, String> _nommer(Iterable<int> touches) {
    final utiles = {for (final n in _notes) n.hauteur.midi};
    return {
      if (noms != NomDesNotes.aucun)
        for (final m in touches)
          if (!estToucheNoire(m) || utiles.contains(m)) m: Hauteur(m).nom(noms),
    };
  }

  /// La distance entre le bas du couloir et une note à jouer maintenant.
  static const _sol = 20.0;

  /// Pour chaque note, le temps avant que sa touche resserve.
  late final _ecarts = () {
    final ecarts = <IdNote, double>{};
    final suivantes = <Hauteur, double>{};
    for (final n in _notes.reversed) {
      ecarts[n.id] = (suivantes[n.hauteur] ?? double.infinity) - n.debut.valeur;
      suivantes[n.hauteur] = n.debut.valeur;
    }
    return ecarts;
  }();

  /// Une noire fait 81 px. Plus si une touche se répète si vite que ses notes se toucheraient.
  late final double _pixelsParNoire =
      (_noteMin + _entreNotes) /
      _ecarts.values
          .fold(1.0, min)
          .clamp((_noteMin + _entreNotes) / 260, (_noteMin + _entreNotes) / 81);
  static const _noteMin = 32.0;
  static const _entreNotes = 7.0;

  Iterable<NoteQuiDescend> _couloir(double position) sync* {
    for (final n in _notes) {
      if (jeu.jouees.contains(n.id) || jeu.ratees.contains(n.id)) continue;
      final bas = _sol + (n.debut.valeur - position) * _pixelsParNoire;
      if (bas > 900 || bas < -NoteQuiDescend.hauteurMax) continue;
      yield NoteQuiDescend(
        touche: n.hauteur.midi,
        position: bas,
        nom: n.hauteur.nom(noms),
        aJouer: jeu.courantes.any((c) => c.id == n.id),
        hauteur: min(NoteQuiDescend.hauteurMax, _ecarts[n.id]! * _pixelsParNoire - _entreNotes),
      );
    }
  }

  /// Avec « moins d'animations », les notes sautent d'un pas à l'autre au lieu de glisser.
  double sansGlisser(double position) =>
      jeu.courantes.isEmpty ? position : jeu.courantes.first.debut.valeur;
}
