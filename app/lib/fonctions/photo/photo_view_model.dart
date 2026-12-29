import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:tok_domaine/tok_domaine.dart';

import '../import/import_view_model.dart';
import '../navigation/navigation_view_model.dart';
import '../services.dart';

/// Une page à lire, et ce qui ne va pas dessus.
@immutable
class PageALire {
  const PageALire(this.chemin, this.defaut);
  final String chemin;
  final DefautDePhoto? defaut;
}

@immutable
class EtatPhoto {
  const EtatPhoto({this.pages = const [], this.installe = false, this.avancee, this.echec});

  final List<PageALire> pages;

  /// Le module photo est là.
  final bool installe;

  /// Le téléchargement du module, de 0 à 1, ou `null` s'il n'a pas commencé.
  final double? avancee;
  final EchecTelechargement? echec;

  /// Le rang de la première page à refaire.
  int? get aRefaire {
    final rang = pages.indexWhere((p) => p.defaut != null);
    return rang < 0 ? null : rang;
  }

  EtatPhoto copie({List<PageALire>? pages, bool? installe}) =>
      EtatPhoto(pages: pages ?? this.pages, installe: installe ?? this.installe);
}

final photoProvider = NotifierProvider<PhotoViewModel, EtatPhoto>(PhotoViewModel.new);

/// Le module photo, puis les pages : les ajouter, les ranger, les remplacer et les lire.
class PhotoViewModel extends Notifier<EtatPhoto> {
  static const extensions = ['jpg', 'jpeg', 'png'];

  Telechargement? _telechargement;

  @override
  EtatPhoto build() => EtatPhoto(installe: _module.installe);

  ModulePhoto get _module => ref.read(modulePhotoProvider);
  int get taille => _module.taille;
  bool get publie => _module.publie;

  void ouvrir() {
    state = state.copie(installe: _module.installe);
    ref.read(navigationProvider.notifier).aller(const LieuPhoto());
  }

  Future<void> telecharger() async {
    if (_telechargement != null || !publie) return;
    final t = _telechargement = _module.telecharger();
    state = EtatPhoto(pages: state.pages, avancee: 0);
    final suivi = t.avancee.listen((a) => state = EtatPhoto(pages: state.pages, avancee: a));
    final echec = await t.fin;
    unawaited(suivi.cancel());
    _telechargement = null;
    if (!ref.mounted) return;
    state = EtatPhoto(
      pages: state.pages,
      installe: echec == null,
      echec: echec == EchecTelechargement.annule ? null : echec,
    );
  }

  void plusTard() {
    _telechargement?.annuler();
    ref.read(navigationProvider.notifier).aller(const LieuImport());
  }

  Future<void> choisir() async {
    final photo = await _demander();
    if (photo != null) await ajouter([photo]);
  }

  Future<String?> _demander() =>
      ref.read(selecteurProvider).choisir(quoi: 'Photos', extensions: extensions);

  Future<void> ajouter(List<String> photos) async {
    for (final photo in photos) {
      final page = await _examiner(photo);
      state = state.copie(pages: [...state.pages, page]);
    }
  }

  Future<PageALire> _examiner(String photo) async {
    final examen = await ref.read(examinateurProvider).examiner(photo);
    return PageALire(photo, examen == null ? DefautDePhoto.abimee : examen.defaut);
  }

  Future<void> remplacer(int rang) async {
    final photo = await _demander();
    if (photo == null || rang >= state.pages.length) return;
    final page = await _examiner(photo);
    state = state.copie(pages: [...state.pages]..[rang] = page);
  }

  void deplacer(int de, int vers) {
    final pages = [...state.pages];
    if (de < 0 || de >= pages.length || vers < 0 || vers >= pages.length) return;
    pages.insert(vers, pages.removeAt(de));
    state = state.copie(pages: pages);
  }

  void retirer(int rang) => state = state.copie(pages: [...state.pages]..removeAt(rang));

  Future<void> lire() async {
    if (state.pages.isEmpty) return;
    final photos = [for (final p in state.pages) p.chemin];
    await ref.read(importProvider.notifier).lirePhotos(photos);
    // Les pages restent si la lecture a raté : on peut en changer une et recommencer.
    if (ref.read(importProvider) is MorceauPret) state = state.copie(pages: const []);
  }
}
