import 'package:test/test.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../jeu/parties.dart';

void main() {
  Doute doute(int mesure, {GenreDeDoute genre = GenreDeDoute.rythme}) =>
      Doute(genre: genre, mesure: mesure, main: Main.droite);
  final ode = lireOde();

  test('CTL-04 un doute est à vérifier, validé ou corrigé', () {
    final relecture = Relecture([doute(2), doute(6)]);
    expect(relecture.aVerifier, hasLength(2));
    final validee = relecture.valider(relecture.doutes.first);
    expect(validee.doutes.map((d) => d.statut), [StatutDeDoute.validee, StatutDeDoute.aVerifier]);
    expect(validee.aVerifier.single.mesure, 6);
  });

  test('CTL-05 un doute à vérifier retient son passage, et lui seul', () {
    final relecture = Relecture([doute(6)]);
    expect([for (final p in ode.passages) relecture.retient(p)?.mesure], [null, 6, null, null]);
    final p = Partie(
      ode,
      Demande(passage: ode.passages[1], mode: Mode.prise, attendre: false, gravable: false),
    );
    p.rejouer(p.partieParfaite());
    expect(p.resultat!.score.valeur, 100);
    expect(p.dits<PassageGrave>(), isEmpty);
  });

  test('CTL-10 signaler deux fois la même mesure ne fait qu’un doute', () {
    var relecture = const Relecture().signaler(6, Main.droite).signaler(6, Main.droite);
    expect(relecture.doutes, hasLength(1));
    relecture = relecture.valider(relecture.doutes.single).signaler(6, Main.droite);
    expect(relecture.aVerifier, hasLength(1));
    expect(relecture.signaler(2, Main.gauche).doutes.first.mesure, 2);
  });

  test('CTL-07 le brouillon décale la suite et retient les gestes', () {
    var b = Brouillon.de(ode, mesure: 6, main: Main.droite, note: IdNote('n27'));
    List<(String, int?, double, double)> notes() => [
      for (final n in b.notes) (n.id.valeur, n.hauteur?.midi, n.debut.valeur, n.duree.valeur),
    ];
    expect((b.choisie, b.remplie.valeur, b.change), (2, 4, false));
    b = b.changerDuree(Beat.demi);
    expect(notes().skip(2), [('n27', 64, 2, 0.5), ('n28', 62, 2.5, 1)]);
    b = b.ajouter().changerHauteur(Hauteur(60));
    expect(notes().map((n) => (n.$2, n.$3)), [(67, 0), (65, 1), (64, 2), (60, 2.5), (62, 3)]);
    b = b.mettreUnSilence();
    expect(b.note!.hauteur, isNull);
    b = b.supprimer();
    expect(b.notes, hasLength(4));
    expect(b.gestes, hasLength(5));
    expect(b.precedent!.notes, hasLength(5));
    // Rien ne change : aucun geste de plus.
    expect(b.changerDuree(b.note!.duree).gestes, hasLength(5));
  });

  test('CTL-07 un accord change de durée d’un bloc', () {
    final accord = petitMorceau([note('a', 60, 0), note('b', 64, 0), note('c', 67, 1)]);
    var b = Brouillon.de(accord, mesure: 1, main: Main.droite).changerDuree(Beat.deux);
    expect(b.notes.map((n) => (n.debut.valeur, n.duree.valeur)), [(0, 2), (0, 2), (2, 1)]);
    b = b.supprimer();
    expect(b.notes.map((n) => n.debut.valeur), [0, 2]);
  });
}
