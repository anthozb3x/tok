import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:tok_domaine/tok_domaine.dart';

import 'fichier_json.dart';

/// Un fichier par morceau dans `progression/`, et `temps.json` à côté.
class DepotProgressionFichier implements DepotProgression {
  DepotProgressionFichier(this.dossier);

  static const version = 2;

  final String dossier;
  final _fichiers = <String, FichierJson>{};

  @override
  final abimes = <String>[];

  FichierJson _fichier(String chemin) =>
      _fichiers.putIfAbsent(chemin, () => FichierJson(p.join(dossier, chemin)));
  FichierJson _disque(IdMorceau id) => _fichier(p.join('progression', '${id.valeur}.json'));
  FichierJson get _suivi => _fichier('temps.json');

  /// Lit un fichier avec [lire]. Illisible, il est mis de côté et signalé.
  Future<T> _ouvrir<T>(FichierJson fichier, T vide, T Function(Map<String, dynamic>) lire) async {
    try {
      return switch (await fichier.lire()) {
        null => vide,
        final Map<String, dynamic> contenu => lire(contenu),
        _ => throw const FormatException('objet attendu'),
      };
    } on FormatException {
      final cote = await fichier.mettreDeCote();
      if (cote != null) abimes.add(cote);
      return vide;
    }
  }

  @override
  Future<Disque> lire(IdMorceau id, {required int passages}) =>
      _ouvrir(_disque(id), Disque(passages), (contenu) {
        final prises = switch (contenu) {
          {'version': version, 'prises': final Map<String, dynamic> prises} => prises,
          {'version': 1, 'passages': final List<dynamic> anciennes} => _depuisV1(anciennes),
          _ => throw const FormatException('version inconnue'),
        };
        return Disque(passages, {
          for (final MapEntry(:key, :value) in prises.entries)
            int.parse(key): _sillon(int.parse(key), value),
        });
      });

  /// La version 1 gardait une liste, sans la main ni le tempo.
  Map<String, dynamic> _depuisV1(List<dynamic> anciennes) => {
    for (final a in anciennes)
      if (a case {'numero': final int numero})
        '$numero': {'mains': MainsJouees.droite.name, 'vitesse': Vitesse.depart.pourcent, ...a},
  };

  Sillon _sillon(int passage, dynamic contenu) {
    if (contenu
        case {
          'score': final int score,
          'mains': final String mains,
          'vitesse': final int vitesse,
          'intensites': final List<dynamic> intensites,
          'date': final String date,
        }
        when Vitesse.min <= vitesse && vitesse <= Vitesse.max && score >= 0 && score <= 100) {
      return Sillon(
        Prise(
          passage: passage,
          score: Score(score),
          mains: MainsJouees.values.asNameMap()[mains] ?? MainsJouees.droite,
          vitesse: Vitesse(vitesse - vitesse % Vitesse.pas),
          intensites: [for (final i in intensites) Force((i as num).toDouble())],
        ),
        DateTime.parse(date),
      );
    }
    throw const FormatException('prise abîmée');
  }

  @override
  Future<void> garder(IdMorceau id, Disque disque) => _disque(id).ecrire({
    'version': version,
    'prises': {
      for (final MapEntry(:key, value: Sillon(:prise, :date)) in disque.sillons.entries)
        '$key': {
          'score': prise.score.valeur,
          'mains': prise.mains.name,
          'vitesse': prise.vitesse.pourcent,
          'intensites': [
            for (final i in prise.intensites) double.parse(i.valeur.toStringAsFixed(3)),
          ],
          'date': date.toIso8601String(),
        },
    },
  });

  @override
  Future<void> oublier(IdMorceau id) async {
    final fichier = File(p.join(dossier, 'progression', '${id.valeur}.json'));
    if (fichier.existsSync()) await fichier.delete();
    if (await dernierMorceau() == id) await _modifierSuivi(retire: 'dernier');
  }

  Future<Map<String, dynamic>> _lireSuivi() =>
      _ouvrir(_suivi, <String, dynamic>{}, (contenu) => contenu);

  Future<void> _modifierSuivi({Map<String, dynamic> pose = const {}, String? retire}) async {
    final contenu = {...await _lireSuivi(), 'version': version, ...pose};
    await _suivi.ecrire(contenu..remove(retire));
  }

  @override
  Future<TempsDeJeu> temps() async => TempsDeJeu({
    if (await _lireSuivi() case {'jours': final Map<String, dynamic> jours})
      for (final MapEntry(:key, :value) in jours.entries)
        if ((DateTime.tryParse(key), value) case (final DateTime jour, final int secondes))
          jour: Duration(seconds: secondes),
  });

  @override
  Future<void> ajouterTemps(DateTime date, Duration duree) async {
    final temps = (await this.temps()).ajouter(date, duree);
    await _modifierSuivi(
      pose: {
        'jours': {
          for (final MapEntry(:key, :value) in temps.jours.entries)
            key.toIso8601String().substring(0, 10): value.inSeconds,
        },
      },
    );
  }

  @override
  Future<IdMorceau?> dernierMorceau() async => switch (await _lireSuivi()) {
    {'dernier': final String id} => IdMorceau(id),
    _ => null,
  };

  @override
  Future<void> retenirDernier(IdMorceau id) => _modifierSuivi(pose: {'dernier': id.valeur});
}
