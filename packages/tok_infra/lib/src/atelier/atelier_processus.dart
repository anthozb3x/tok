import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:tok_domaine/tok_domaine.dart';

/// Lance l'atelier Python et lit ce qu'il dit, une ligne de JSON à la fois.
class AtelierProcessus implements Atelier {
  const AtelierProcessus(this.commande, {this.dossierDeTravail});

  /// Par exemple `['python3', '-m', 'atelier']`, ou l'exécutable livré.
  final List<String> commande;
  final String? dossierDeTravail;

  @override
  Travail importer(String fichier, {required String vers, bool remplacer = false}) =>
      _lancer(['importer', fichier, '--vers', vers, if (remplacer) '--remplacer'], vers);

  @override
  Travail redessiner(String dossier) => _lancer(['redessiner', dossier], dossier);

  @override
  Travail lirePhotos(List<String> photos, {required String vers, required List<String> lecteur}) =>
      _lancer(['lire-photo', ...photos, '--vers', vers, '--lecteur', jsonEncode(lecteur)], vers);

  @override
  Travail corriger(String dossier, {required int mesure, required List<Correction> gestes}) =>
      _lancer([
        'corriger',
        dossier,
        '--mesure',
        '$mesure',
        '--gestes',
        jsonEncode([for (final g in gestes) _decrire(g)]),
      ], dossier);

  @override
  Travail annuler(String dossier) => _lancer(['annuler', dossier], dossier);

  static Map<String, Object?> _decrire(Correction c) => switch (c) {
    ChangerNote(:final hauteur, :final duree) => {
      'geste': 'changer',
      'id': c.id.valeur,
      'midi': ?hauteur?.midi,
      'duree': ?duree?.valeur,
    },
    MettreUnSilence() => {'geste': 'silence', 'id': c.id.valeur},
    SupprimerNote() => {'geste': 'supprimer', 'id': c.id.valeur},
    AjouterNote(:final apres, :final hauteur, :final duree) => {
      'geste': 'ajouter',
      'id': c.id.valeur,
      'apres': apres.valeur,
      'midi': hauteur.midi,
      'duree': duree.valeur,
    },
  };

  Travail _lancer(List<String> arguments, String dossier) =>
      _TravailProcessus(this, arguments, dossier);
}

class _TravailProcessus implements Travail {
  _TravailProcessus(this._atelier, this._arguments, this._dossier) {
    fin = _executer();
  }

  final AtelierProcessus _atelier;
  final List<String> _arguments;
  final String _dossier;
  final _avancement = StreamController<Avancement>.broadcast();
  Process? _processus;
  bool _annule = false;
  EchecImport? _echec;

  @override
  Stream<Avancement> get avancement => _avancement.stream;

  @override
  late final Future<EchecImport?> fin;

  @override
  void annuler() {
    _annule = true;
    _processus?.kill();
  }

  Future<EchecImport?> _executer() async {
    try {
      final processus = _processus = await Process.start(
        _atelier.commande.first,
        [..._atelier.commande.skip(1), ..._arguments],
        workingDirectory: _atelier.dossierDeTravail,
        environment: const {'PYTHONIOENCODING': 'utf-8'},
      );
      if (_annule) processus.kill();
      final erreurs = processus.stderr.transform(const Utf8Decoder(allowMalformed: true)).join();
      await processus.stdout
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter())
          .forEach(_ligne);
      final code = await processus.exitCode;
      if (_annule) {
        _effacerChantier();
        return const EchecImport(RaisonEchec.annule);
      }
      if (_echec != null) return _echec;
      return code == 0 ? null : EchecImport(RaisonEchec.illisible, await erreurs);
    } on ProcessException catch (e) {
      return EchecImport(RaisonEchec.atelierAbsent, '$e');
    } on IOException catch (e) {
      return EchecImport(RaisonEchec.illisible, '$e');
    } finally {
      await _avancement.close();
    }
  }

  void _ligne(String ligne) {
    final Object? lu;
    try {
      lu = jsonDecode(ligne);
    } on FormatException {
      return;
    }
    switch (lu) {
      case {'erreur': final String code}:
        final raison = RaisonEchec.values.asNameMap()[code] ?? RaisonEchec.illisible;
        _echec = EchecImport(raison, '${lu['detail'] ?? code}');
      case {'etape': final String etape, 'fait': final int fait, 'total': final int total}:
        _avancement.add((etape: etape, fait: fait, total: total));
    }
  }

  /// Sous Windows, un processus arrêté ne range rien derrière lui.
  void _effacerChantier() {
    final chantier = Directory(p.join(p.dirname(_dossier), '.${p.basename(_dossier)}.chantier'));
    try {
      if (chantier.existsSync()) chantier.deleteSync(recursive: true);
    } on FileSystemException {
      // Le prochain import de ce morceau l'effacera.
    }
  }
}
