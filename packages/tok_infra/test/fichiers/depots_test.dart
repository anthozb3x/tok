import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tok_application/tok_application.dart';
import 'package:tok_domaine/tok_domaine.dart';
import 'package:tok_infra/tok_infra.dart';

const racine = '../..';
const idOde = IdMorceau('ode-a-la-joie');

Future<Map<String, List<int>>> ode() async {
  final dossier = Directory('$racine/app/assets/morceaux/ode-a-la-joie');
  return {
    for (final f in dossier.listSync(recursive: true).whereType<File>())
      f.path.substring(dossier.path.length + 1).replaceAll(r'\', '/'): f.readAsBytesSync(),
  };
}

Prise prise(int passage, int score) => Prise(
  passage: passage,
  score: Score(score),
  mains: MainsJouees.lesDeux,
  vitesse: Vitesse(90),
  intensites: [Force(0.25), Force(0), Force(1)],
);

void main() {
  late Directory tmp;
  late DepotMorceauxDossier depot;
  late DepotProgressionFichier progression;
  final hier = DateTime(2026, 12, 28, 20);

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('tok');
    depot = DepotMorceauxDossier(
      tmp.path,
      AtelierProcessus([
        Platform.isWindows ? 'python' : 'python3',
        '-m',
        'atelier',
      ], dossierDeTravail: '$racine/atelier'),
      exemples: {idOde.valeur: ode},
    );
    progression = DepotProgressionFichier(tmp.path);
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  File copier(String nom, {String Function(String)? retoucher}) {
    final texte = File('$racine/morceaux/ode-a-la-joie/source.musicxml').readAsStringSync();
    return File('${tmp.path}/$nom')..writeAsStringSync(retoucher?.call(texte) ?? texte);
  }

  test('REP-02 l’Ode est là au premier lancement, et ne revient pas toute seule', () async {
    expect(await depot.lister(), isEmpty);
    await depot.installerExemples();
    final fiche = (await depot.lister()).single;
    expect((fiche.titre, fiche.mesures, fiche.passages, fiche.mains), ('Ode à la joie', 16, 4, 2));
    final ouvert = (await depot.ouvrir(idOde))!;
    expect((ouvert.dessins.rubans.length, ouvert.dessins.pages.length), (4, 4));
    await depot.supprimer(idOde);
    await depot.installerExemples();
    expect(await depot.lister(), isEmpty);
    await depot.installerExemples(encore: true);
    expect(await depot.lister(), hasLength(1));
  });

  test('REP-07 un import raté n’ajoute rien', () async {
    final faux = File('${tmp.path}/faux.musicxml')..writeAsStringSync('bonjour');
    final resultat = await depot.ajouter(faux.path).resultat;
    expect((resultat as AjoutEchoue).echec.raison, RaisonEchec.illisible);
    expect(await depot.lister(), isEmpty);
    expect(Directory('${tmp.path}/morceaux').listSync(), isEmpty);
  });

  test('REP-08 remplacer garde la progression si les id des notes n’ont pas changé', () async {
    final ajouter = AjouterMorceau(depot, progression);
    final fichier = copier('Für Élise.musicxml');
    final fiche = ((await ajouter(fichier.path).resultat) as MorceauAjoute).fiche;
    expect(fiche.id.valeur, 'fur-elise');
    await progression.garder(fiche.id, Disque(4).graver(prise(1, 90), hier).disque);

    // Le même contenu sous un autre nom est reconnu.
    expect((await ajouter.dejaLa(copier('autre.musicxml').path))?.id, fiche.id);
    expect(await ajouter.dejaLa(copier('x.musicxml', retoucher: (t) => '$t\n').path), isNull);

    Future<int> graves() async => (await progression.lire(fiche.id, passages: 4)).graves;
    copier('Für Élise.musicxml', retoucher: (t) => t.replaceFirst('minute>100', 'minute>90'));
    await (await ajouter.remplacer(fichier.path, fiche.id)).resultat;
    expect((await depot.ouvrir(fiche.id))!.morceau.tempo.parMinute, 90);
    expect(await graves(), 1);
    copier('Für Élise.musicxml', retoucher: (t) => t.replaceFirst('id="n1"', 'id="neuve"'));
    await (await ajouter.remplacer(fichier.path, fiche.id)).resultat;
    expect(await graves(), 0);
    expect(await depot.lister(), hasLength(1));
    // « Garder les deux » trouve un nouveau nom.
    final deux = (await ajouter(fichier.path).resultat) as MorceauAjoute;
    expect(deux.fiche.id.valeur, 'fur-elise-2');
  });

  test('REP-09 renommer reste après un redémarrage', () async {
    await depot.installerExemples();
    await depot.renommer(idOde, titre: 'Hymne', compositeur: 'L. v. B.');
    final fiche = (await DepotMorceauxDossier(
      tmp.path,
      const AtelierProcessus(['']),
    ).lister()).single;
    expect((fiche.titre, fiche.compositeur), ('Hymne', 'L. v. B.'));
    expect((await depot.ouvrir(idOde))!.morceau.notes, hasLength(81));
  });

  test(
    'REP-11 les morceaux sont dans le dossier des données, un dossier abîmé est ignoré',
    () async {
      expect(depot.dossier, tmp.path);
      await depot.installerExemples();
      expect(Directory('${tmp.path}/morceaux/ode-a-la-joie').existsSync(), isTrue);
      File('${tmp.path}/morceaux/casse/morceau.json')
        ..createSync(recursive: true)
        ..writeAsStringSync('{"version": 1');
      expect(await depot.lister(), hasLength(1));
      expect(await depot.ouvrir(const IdMorceau('casse')), isNull);
      File('${tmp.path}/morceaux/ode-a-la-joie/ruban/02.svg').deleteSync();
      expect((await depot.ouvrir(idOde))!.dessins.absents, isTrue);
    },
  );

  test('PRO-01 une prise se garde avec son score, sa main, ses intensités et sa date', () async {
    await progression.garder(idOde, Disque(4).graver(prise(2, 87), hier).disque);
    final disque = await DepotProgressionFichier(tmp.path).lire(idOde, passages: 4);
    final Sillon(prise: relue, :date) = disque.sillons[2]!;
    expect(
      (relue.score.valeur, relue.mains, relue.vitesse.pourcent),
      (87, MainsJouees.lesDeux, 90),
    );
    expect(relue.intensites.map((i) => i.valeur), [0.25, 0, 1]);
    expect(date, hier);
  });

  test('PRO-03 une écriture coupée laisse l’ancienne version', () async {
    final disque = Disque(4).graver(prise(1, 90), hier).disque;
    await progression.garder(idOde, disque);
    // L'app est tuée pendant qu'elle prépare la nouvelle version.
    File('${tmp.path}/progression/ode-a-la-joie.json.neuf')
        .writeAsStringSync('{"version": 2, "pri');
    final apres = DepotProgressionFichier(tmp.path);
    expect((await apres.lire(idOde, passages: 4)).graves, 1);
    expect(apres.abimes, isEmpty);
    // Et des écritures lancées ensemble se suivent sans se mélanger.
    await Future.wait([
      for (var i = 0; i < 20; i++) apres.garder(idOde, i.isEven ? disque : Disque(4)),
    ]);
    expect((await apres.lire(idOde, passages: 4)).graves, 0);
  });

  test('PRO-04 un fichier illisible est mis de côté, pas effacé', () async {
    final fichier = File('${tmp.path}/progression/ode-a-la-joie.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('{"version": 2, "prises": {"1": {"score": 900}}}');
    expect((await progression.lire(idOde, passages: 4)).graves, 0);
    expect(progression.abimes, ['${fichier.path}.abime']);
    expect(File('${fichier.path}.abime').readAsStringSync(), contains('900'));
    await progression.garder(idOde, Disque(4).graver(prise(1, 90), hier).disque);
    expect((await progression.lire(idOde, passages: 4)).graves, 1);
  });

  test('PRO-05 le format a une version, et l’ancien est converti', () async {
    final fichier = File('${tmp.path}/progression/ode-a-la-joie.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '{"version": 1, "passages": [{"numero": 3, "score": 88, '
        '"intensites": [0.5], "date": "2026-12-01T10:00:00"}]}',
      );
    final disque = await progression.lire(idOde, passages: 4);
    expect(disque.prise(3)!.score.valeur, 88);
    expect(disque.prise(3)!.mains, MainsJouees.droite);
    await progression.garder(idOde, disque);
    expect((jsonDecode(fichier.readAsStringSync()) as Map)['version'], 2);
    expect(progression.abimes, isEmpty);
  });

  test('PRO-06 PRO-08 le temps de jeu et le dernier morceau se gardent', () async {
    await progression.ajouterTemps(hier, const Duration(minutes: 3));
    await progression.ajouterTemps(hier, const Duration(seconds: 30));
    await progression.retenirDernier(idOde);
    final apres = DepotProgressionFichier(tmp.path);
    expect((await apres.temps()).jours, {DateTime(2026, 12, 28): const Duration(seconds: 210)});
    expect(await apres.dernierMorceau(), idOde);
    await apres.oublier(idOde);
    expect(await apres.dernierMorceau(), isNull);
    expect((await apres.temps()).jours, hasLength(1));
  });

  test('CTL-08 CTL-09 une correction passe par l’atelier, se relit et s’annule', () async {
    final fichier = copier(
      'fausse.musicxml',
      retoucher: (t) => t.replaceFirst(
        '<note id="n27"><pitch><step>E</step><octave>4</octave></pitch><duration>2',
        '<note id="n27"><pitch><step>E</step><octave>4</octave></pitch><duration>1',
      ),
    );
    final fiche = ((await depot.ajouter(fichier.path).resultat) as MorceauAjoute).fiche;
    await progression.garder(
      fiche.id,
      Disque(4).graver(prise(1, 90), hier).disque.graver(prise(2, 90), hier).disque,
    );
    final ouvert = (await depot.ouvrir(fiche.id))!;
    final doute = ouvert.relecture.aVerifier.single;
    expect((doute.genre, doute.mesure, doute.trouve!.valeur), (GenreDeDoute.rythme, 6, 3.5));
    expect(ouvert.corrige, isFalse);

    final brouillon = Brouillon.de(
      ouvert.morceau,
      mesure: 6,
      main: Main.droite,
    ).choisir(2).changerDuree(Beat.un).changerHauteur(Hauteur(61)).ajouter().supprimer();
    final corriger = CorrigerMesure(depot, progression);
    expect(await corriger(ouvert, brouillon), isNull);
    final apres = (await depot.ouvrir(fiche.id))!;
    // Ce que l'éditeur montrait est ce que l'atelier a écrit.
    expect(
      [
        for (final n in Brouillon.de(apres.morceau, mesure: 6, main: Main.droite).notes)
          (n.id, n.hauteur, n.debut.valeur, n.duree.valeur),
      ],
      [for (final n in brouillon.notes) (n.id, n.hauteur, n.debut.valeur, n.duree.valeur)],
    );
    expect(apres.relecture.aVerifier, isEmpty);
    expect(apres.corrige, isTrue);
    expect((await progression.lire(fiche.id, passages: 4)).sillons.keys, [1]);

    expect(await corriger.annuler(apres), isNull);
    final revenu = (await depot.ouvrir(fiche.id))!;
    expect(revenu.relecture.aVerifier, hasLength(1));
    expect(revenu.morceau.notes.firstWhere((n) => n.id.valeur == 'n27').duree.valeur, 0.5);
  });

  test('CTL-04 le statut d’un doute se garde, et un contrôle abîmé ne bloque rien', () async {
    await depot.installerExemples();
    final relecture = const Relecture().signaler(6, Main.gauche);
    await depot.garderRelecture(idOde, relecture.valider(relecture.doutes.single));
    final doute = (await depot.ouvrir(idOde))!.relecture.doutes.single;
    expect((doute.genre, doute.main), (GenreDeDoute.signale, Main.gauche));
    expect(doute.statut, StatutDeDoute.validee);
    File('${tmp.path}/morceaux/ode-a-la-joie/controle.json').writeAsStringSync('{');
    expect((await depot.ouvrir(idOde))!.relecture.doutes, isEmpty);
  });
}
