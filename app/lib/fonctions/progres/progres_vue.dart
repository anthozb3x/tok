import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domaine/tok_domaine.dart' hide Sillon;

import '../ecran_simple.dart';
import '../morceau/livre_vue.dart';
import '../navigation/navigation_view_model.dart';
import '../textes.dart';
import 'progres_view_model.dart';

const _entete = EnteteTok(onglet: Onglet.progres);
const _jours = ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'];

/// Ce que la carte peut montrer sans défiler.
const _morceauxVisibles = 3;

class ProgresVue extends ConsumerWidget {
  const ProgresVue({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etat = ref.watch(progresProvider).value;
    if (etat == null) return const EcranTok(titre: 'Progrès', entete: _entete);
    final vm = ref.read(progresProvider.notifier);
    final suite = etat.dernier ?? etat.morceaux.firstOrNull;
    void continuer() => suite == null
        ? ref.read(navigationProvider.notifier).aller(const LieuRepertoire())
        : vm.ouvrir(suite);
    return etat.vide ? _invitation(etat, continuer) : _progres(etat, vm, suite, continuer);
  }
}

String? _alerte(EtatProgres etat) => etat.abimes.isEmpty
    ? null
    : 'Un fichier de progression était illisible. Je l’ai gardé de côté.';

EcranTok _invitation(EtatProgres etat, VoidCallback continuer) => ecranSimple(
  nom: 'Progrès',
  entete: _entete,
  titre: TitreEcran(
    'Tout commence là.',
    phrase:
        _alerte(etat) ??
        'Grave un premier passage. Tes disques et tes minutes au piano s’afficheront ici.',
  ),
  details: const [
    DisqueDessine(sillons: [null, null, null, null], taille: 240),
  ],
  piano: const PianoQuiMarche(taille: 206),
  etiquettes: [
    Etiquette(touche: 65, texte: 'Jouer un premier passage', principale: true, action: continuer),
  ],
);

EcranTok _progres(
  EtatProgres etat,
  ProgresViewModel vm,
  Rangement? suite,
  VoidCallback continuer,
) => ecranSimple(
  nom: 'Progrès',
  entete: _entete,
  haut: 98,
  titre: TitreEcran(
    '${pluriel(etat.graves, 'passage')} ${etat.graves > 1 ? 'gravés' : 'gravé'}',
    taille: 92,
    note: _alerte(etat),
  ),
  details: [
    IntrinsicHeight(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          CarteTok(
            largeur: 600,
            contenu: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TexteTok('Cette semaine', ecriture: Ecriture.titre),
                TexteTok('${duree(etat.total)} au piano', ecriture: Ecriture.note),
                const SizedBox(height: 16),
                SemaineAuPiano(
                  jours: [
                    for (final (jour, temps) in etat.semaine)
                      (nom: _jours[jour.weekday - 1], minutes: minutes(temps), temps: duree(temps)),
                  ],
                ),
              ],
            ),
          ),
          CarteTok(
            largeur: 470,
            contenu: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TexteTok('Tes morceaux', ecriture: Ecriture.titre),
                for (final m in etat.morceaux.take(_morceauxVisibles))
                  LigneDeMorceau(
                    titre: m.fiche.titre,
                    detail: _detail(m.disque),
                    sillons: sillonsDe(m.disque),
                    action: () => vm.ouvrir(m),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  ],
  piano: const PianoQuiMarche(taille: 206),
  etiquettes: [
    Etiquette(
      touche: 65,
      texte: suite == null ? 'Choisir un morceau' : _reprendre(suite.fiche.titre),
      principale: true,
      action: continuer,
    ),
  ],
);

/// Un titre trop long pour une étiquette n'y entre pas : il est déjà en tête de la liste.
String _reprendre(String titre) =>
    titre.length > 28 ? 'Reprendre ce morceau' : 'Reprendre « $titre »';

String _detail(Disque disque) {
  if (disque.graves == 0) return 'Pas commencé';
  final passages = '${pluriel(disque.graves, 'passage')} sur ${disque.passages}';
  return disque.complet
      ? '$passages, en entier'
      : '$passages, meilleure prise ${pourcent(disque.meilleurScore!.valeur)}';
}
