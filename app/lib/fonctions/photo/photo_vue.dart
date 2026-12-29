import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';

import '../ecran_simple.dart';
import '../textes.dart';
import 'photo_view_model.dart';

/// Lire une partition papier : le module (écran 15), puis les pages (écran 16).
class PhotoVue extends ConsumerWidget {
  const PhotoVue({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(photoProvider);
    final vm = ref.read(photoProvider.notifier);
    return etat.installe ? _pages(etat, vm) : _module(etat, vm);
  }
}

String _megaoctets(int octets) => '${(octets / 1e6).round()} Mo';

EcranTok _module(EtatPhoto etat, PhotoViewModel vm) {
  final avancee = etat.avancee;
  final phrase = !vm.publie
      ? 'Le module qui lit les photos n’est pas encore publié.\n'
            'En attendant, ajoute un fichier .musicxml, .mxl ou .mid.'
      : etat.echec?.message ??
            'Pour lire tes photos, je télécharge un module. Une seule fois.\n'
                'Ensuite tout se passe sur ton PC, sans internet.';
  return ecranSimple(
    nom: 'Télécharger le module photo',
    haut: 96,
    titre: TitreEcran(
      'Il me faut des lunettes.',
      phrase: avancee == null
          ? phrase
          : '${(avancee * 100).round()} % de ${_megaoctets(vm.taille)}. Je range tout à la fin.',
    ),
    details: [Lunettes(avancee: avancee)],
    piano: const PianoQuiMarche(taille: 236),
    etiquettes: [
      Etiquette(touche: 48, texte: avancee == null ? 'Plus tard' : 'Annuler', action: vm.plusTard),
      if (vm.publie && avancee == null)
        Etiquette(
          touche: 67,
          texte: 'Télécharger, ${_megaoctets(vm.taille)}',
          principale: true,
          action: vm.telecharger,
        ),
    ],
    retour: vm.plusTard,
  );
}

EcranTok _pages(EtatPhoto etat, PhotoViewModel vm) {
  final refaire = etat.aRefaire;
  final vide = etat.pages.isEmpty;
  return ecranSimple(
    nom: 'Ranger les pages',
    haut: 100,
    titre: TitreEcran(
      vide ? 'Montre-moi ta feuille.' : 'Dans le bon ordre ?',
      phrase: vide
          ? 'Pose-la à plat, sans ombre, et prends chaque page en photo.'
          : refaire == null
          ? 'Glisse les pages pour les ranger.'
          : 'Glisse les pages pour les ranger. '
                'La ${refaire + 1} est à refaire : '
                '${minuscule(etat.pages[refaire].defaut!.raison)}.',
    ),
    details: [
      if (!vide)
        RangeeDePages(
          pages: [
            for (final (i, p) in etat.pages.indexed)
              PageDePhoto(titre: 'Page ${i + 1}', image: p.chemin, avertissement: p.defaut?.court),
          ],
          onDeplacer: vm.deplacer,
          onRetirer: vm.retirer,
        ),
    ],
    piano: const PianoQuiMarche(taille: 236),
    etiquettes: [
      if (refaire != null)
        Etiquette(
          touche: 45,
          texte: 'Refaire la page ${refaire + 1}',
          action: () => vm.remplacer(refaire),
        )
      else
        Etiquette(touche: 45, texte: 'Retour', action: vm.plusTard),
      Etiquette(
        touche: 57,
        texte: vide ? 'Choisir une photo' : 'Ajouter une page',
        principale: vide,
        action: vm.choisir,
      ),
      if (!vide)
        Etiquette(
          touche: 69,
          texte: etat.pages.length > 1 ? 'Lire les pages' : 'Lire la page',
          principale: true,
          action: vm.lire,
        ),
    ],
    retour: vm.plusTard,
  );
}
