import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Sillon;

import '../ecran_simple.dart';
import '../textes.dart';
import 'controle_view_model.dart';

const _noms = ['Ronde', 'Blanche', 'Noire', 'Croche'];

/// L'écran 19 : on choisit une note, on joue la bonne, on choisit sa durée.
EcranTok correction(Verification v, ControleViewModel vm, {required NomDesNotes noms}) {
  final b = v.brouillon!;
  final note = b.note;
  final duree = note?.duree.valeur ?? 1;
  final pointee = Brouillon.figures.any((f) => f.valeur * 1.5 == duree);
  final simple = pointee ? duree / 1.5 : duree;
  final attendue = v.mesure.dureeAttendue;
  return ecranSimple(
    nom: 'Corriger la mesure ${b.mesure}',
    haut: 92,
    titre: TitreEcran(
      note?.hauteur == null ? 'Joue une note.' : 'Joue la bonne note.',
      dessus: 'Mesure ${b.mesure}, ${b.main == Main.droite ? 'main droite' : 'main gauche'}',
      taille: 96,
    ),
    details: [
      CarteTok(
        contenu: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 28,
          children: [
            MesureAModifier(
              notes: [
                for (final n in b.notes)
                  (
                    midi: n.hauteur?.midi,
                    debut: n.debut.valeur,
                    duree: n.duree.valeur,
                    nom: n.hauteur == null ? 'silence' : nomParle(n.hauteur!, noms),
                  ),
              ],
              choisie: b.choisie,
              temps: attendue.valeur,
              grave: b.main == Main.gauche,
              onChoix: vm.choisir,
            ),
            Row(
              spacing: 8,
              children: [
                for (final (i, figure) in Brouillon.figures.indexed)
                  BoutonDeFigure(
                    duree: figure.valeur,
                    nom: _noms[i],
                    choisie: simple == figure.valeur,
                    action: () => vm.changerDuree(figure),
                  ),
              ],
            ),
          ],
        ),
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          BoutonTok(
            pointee ? 'Enlever le point' : 'Pointer',
            style: StyleBouton.clair,
            action: () => vm.changerDuree(Beat(pointee ? simple : duree * 1.5)),
          ),
          BoutonTok(
            'Ajouter une note',
            style: StyleBouton.clair,
            action: () => vm.modifier((b) => b.ajouter()),
          ),
          BoutonTok(
            'Supprimer la note',
            style: StyleBouton.clair,
            action: () => vm.modifier((b) => b.supprimer()),
          ),
        ],
      ),
      TexteTok(
        v.occupe
            ? 'J’écris et je redessine.'
            : v.message ??
                  'Appuie sur ton clavier pour changer la note, puis choisis sa durée. '
                      '${_remplissage(b, v.mesure)}',
        ecriture: Ecriture.fort,
      ),
    ],
    piano: const PianoQuiMarche(taille: 236),
    clavierLibre: true,
    clavier: ClavierDuJoueur(
      etats: {?note?.hauteur?.midi: EtatTouche.aJouer},
      noms: {if (note?.hauteur case final h?) h.midi: h.nom(noms)},
    ),
    etiquettes: [
      Etiquette(touche: 47, texte: b.precedent == null ? 'Retour' : 'Annuler', action: vm.annuler),
      Etiquette(
        touche: 55,
        texte: 'Mettre un silence',
        action: () => vm.modifier((b) => b.mettreUnSilence()),
      ),
      Etiquette(
        touche: 72,
        texte: 'Valider la mesure',
        principale: true,
        action: vm.validerLaMesure,
      ),
    ],
    retour: vm.annuler,
  );
}

String _remplissage(Brouillon b, Mesure mesure) {
  final temps = b.remplie.valeur / mesure.unTemps.valeur;
  return '${decimal(temps)} temps sur ${mesure.temps}.';
}
