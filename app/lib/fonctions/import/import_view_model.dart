import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../controle/controle_view_model.dart';
import '../navigation/navigation_view_model.dart';
import '../photo/photo_view_model.dart';
import '../repertoire/repertoire_view_model.dart';
import '../services.dart';
import 'import_etat.dart';

export 'import_etat.dart';

final importProvider = NotifierProvider<ImportViewModel, EtatImport>(ImportViewModel.new);

class ImportViewModel extends Notifier<EtatImport> {
  static const partitions = ['musicxml', 'xml', 'mxl'];
  static const midi = ['mid', 'midi'];

  Travail? _travail;

  @override
  EtatImport build() => const ChoixDuFichier();

  NavigationViewModel get _navigation => ref.read(navigationProvider.notifier);
  RepertoireViewModel get _repertoire => ref.read(repertoireProvider.notifier);

  Future<void> choisir([List<String> extensions = const [...partitions, ...midi]]) async {
    final fichier = await ref
        .read(selecteurProvider)
        .choisir(quoi: 'Partitions et MIDI', extensions: extensions);
    if (fichier != null) await proposer(fichier);
  }

  /// Ce qu'on a déposé dans la fenêtre : un morceau, ou les photos de ses pages.
  Future<void> deposer(List<String> fichiers) async {
    final photos = [
      for (final f in fichiers)
        if (PhotoViewModel.extensions.contains(_extension(f))) f,
    ];
    if (photos.isEmpty) return proposer(fichiers.first);
    final photo = ref.read(photoProvider.notifier)..ouvrir();
    await photo.ajouter(photos);
  }

  Future<void> lirePhotos(List<String> photos) async {
    if (_travail != null) return;
    _navigation.aller(const LieuImport());
    final lecteur = ref.read(modulePhotoProvider).commande;
    await _suivre(ref.read(depotMorceauxProvider).ajouterPhotos(photos, lecteur: lecteur));
  }

  static String _extension(String fichier) => fichier.split('.').last.toLowerCase();

  /// Un fichier choisi ou déposé dans la fenêtre. Un import à la fois.
  Future<void> proposer(String fichier) async {
    if (_travail != null) return;
    _navigation.aller(const LieuImport());
    if (![...partitions, ...midi].contains(_extension(fichier))) {
      state = const ImportRate(EchecImport(RaisonEchec.formatInconnu));
      return;
    }
    final deja = await ref.read(ajouterMorceauProvider).dejaLa(fichier);
    if (deja != null) {
      state = DejaLa(fichier, deja);
    } else {
      await _suivre(ref.read(ajouterMorceauProvider)(fichier));
    }
  }

  Future<void> remplacer() async {
    if (state case DejaLa(:final fichier, :final fiche)) {
      state = const LectureEnCours();
      await _suivre(await ref.read(ajouterMorceauProvider).remplacer(fichier, fiche.id));
    }
  }

  Future<void> garderLesDeux() async {
    if (state case DejaLa(:final fichier)) {
      await _suivre(ref.read(ajouterMorceauProvider)(fichier));
    }
  }

  Future<void> _suivre(ImportEnCours enCours) async {
    _travail = enCours.travail;
    state = const LectureEnCours();
    final suivi = enCours.travail.avancement.listen((a) => state = LectureEnCours(avancement: a));
    final resultat = await enCours.resultat;
    unawaited(suivi.cancel());
    _travail = null;
    if (!ref.mounted) return;
    switch (resultat) {
      case MorceauAjoute(:final fiche):
        await _repertoire.actualiser(choisir: fiche.id);
        state = MorceauPret(fiche, titre: fiche.titre, compositeur: fiche.compositeur);
      case AjoutEchoue(:final echec):
        state = echec.raison == RaisonEchec.annule ? const ChoixDuFichier() : ImportRate(echec);
    }
  }

  void annuler() {
    _travail?.annuler();
    if (_travail == null) recommencer();
  }

  void recommencer() => state = const ChoixDuFichier();

  void auRepertoire() {
    if (_travail == null) recommencer();
    _navigation.aller(const LieuRepertoire());
  }

  void ecrireTitre(String titre) => _ecrire((p) => p.copie(titre: titre));
  void ecrireCompositeur(String nom) => _ecrire((p) => p.copie(compositeur: nom));

  void _ecrire(MorceauPret Function(MorceauPret) modifier) {
    if (state case final MorceauPret pret) state = modifier(pret);
  }

  Future<void> ranger() async {
    await _garderLesNoms();
    auRepertoire();
  }

  Future<void> jouer() async {
    if (state case MorceauPret(:final fiche)) {
      await _garderLesNoms();
      recommencer();
      await _repertoire.ouvrirCelui(fiche.id, passage: 1);
    }
  }

  /// Un morceau douteux se vérifie avant de se jouer. Lu sur papier, il s'écoute ensuite en
  /// suivant la photo.
  Future<void> verifier() async {
    if (state case MorceauPret(:final fiche)) {
      await _garderLesNoms();
      recommencer();
      await ref.read(controleProvider.notifier).ouvrir(fiche.id);
    }
  }

  void reprendreLaPhoto() {
    recommencer();
    ref.read(photoProvider.notifier).ouvrir();
  }

  Future<void> _garderLesNoms() async {
    if (state case MorceauPret(:final fiche, :final titre, :final compositeur)) {
      if (titre == fiche.titre && compositeur == fiche.compositeur) return;
      await ref
          .read(depotMorceauxProvider)
          .renommer(
            fiche.id,
            titre: titre.trim().isEmpty ? fiche.titre : titre.trim(),
            compositeur: compositeur.trim(),
          );
      await _repertoire.actualiser(choisir: fiche.id);
    }
  }
}
