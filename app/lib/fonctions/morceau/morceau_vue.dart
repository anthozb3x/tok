import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';

import '../controle/controle_view_model.dart';
import '../navigation/navigation_view_model.dart';
import '../reglages/reglages_view_model.dart';
import 'arret_vue.dart';
import 'jeu_vue.dart';
import 'livre_vue.dart';
import 'morceau_etat.dart';
import 'morceau_view_model.dart';

/// L'onglet « Morceau ». Toutes les phases partagent un seul `EcranTok` : le clavier zoome
/// et l'écran passe en encre sans coupure.
class MorceauVue extends ConsumerStatefulWidget {
  const MorceauVue({super.key});

  @override
  ConsumerState<MorceauVue> createState() => _MorceauVueState();
}

class _MorceauVueState extends ConsumerState<MorceauVue> with SingleTickerProviderStateMixin {
  late final Ticker _images = createTicker((_) => setState(_vm.avancer));

  MorceauViewModel get _vm => ref.read(morceauProvider.notifier);

  @override
  void dispose() {
    _images.dispose();
    super.dispose();
  }

  void _animer({required bool enJeu}) {
    if (enJeu == _images.isActive) return;
    enJeu ? _images.start() : _images.stop();
  }

  @override
  Widget build(BuildContext context) {
    final etat = ref.watch(morceauProvider);
    _animer(
      enJeu: switch (etat) {
        MorceauPose(phase: EnJeu(fini: false)) => true,
        _ => false,
      },
    );
    return switch (etat) {
      AucunMorceau(:final introuvable) => _vide(introuvable: introuvable),
      final MorceauPose pose => _phase(pose),
    };
  }

  EcranTok _phase(MorceauPose pose) => switch (pose.phase) {
    AuLivre() => livre(pose, _vm, verifier: () => _verifier(pose), horsClavier: _horsClavier(pose)),
    final EnJeu jeu => _jeu(pose, jeu),
    final EnPause p => pause(pose, p, _vm),
    final AuBilan b => bilan(pose, b, _vm, verifier: () => _verifier(pose)),
    final PriseGravee g => gravee(pose, g, _vm),
    ToutEstGrave() => toutEstGrave(pose, _vm, autreMorceau: _auRepertoire),
  };

  int _horsClavier(MorceauPose pose) => ref
      .watch(reglagesProvider.select((r) => r.etendue))
      .manquantes(pose.morceau.notesDe(pose.passage).where((n) => pose.mains.comprend(n.main)));

  EcranTok _jeu(MorceauPose pose, EnJeu jeu) {
    final vue = VueDuJeu(
      pose,
      jeu,
      _vm,
      noms: ref.watch(reglagesProvider.select((r) => r.noms)),
      plage: Ambiance.de(context).plage,
    );
    final immobile = MediaQuery.disableAnimationsOf(context);
    final position = _vm.position;
    return vue.ecran(position: immobile ? vue.sansGlisser(position) : position);
  }

  void _verifier(MorceauPose pose) => ref
      .read(controleProvider.notifier)
      .ouvrir(pose.pupitre.ouvert.id, mesure: pose.doute?.mesure);

  void _auRepertoire() => ref.read(navigationProvider.notifier).aller(const LieuRepertoire());

  EcranTok _vide({required bool introuvable}) => EcranTok(
    titre: 'Aucun morceau ouvert',
    entete: const EnteteTok(onglet: Onglet.morceau),
    haut: 116,
    contenu: TitreEcran(
      introuvable ? 'Il n’est plus là.' : 'Rien sur le pupitre.',
      phrase: introuvable
          ? 'Je n’arrive pas à ouvrir ce morceau. Choisis-en un autre.'
          : 'Choisis un morceau dans ton répertoire.',
    ),
    piano: const PianoQuiMarche(pose: Pose.dodo),
    etiquettes: [
      Etiquette(touche: 67, texte: 'Choisir un morceau', principale: true, action: _auRepertoire),
    ],
  );
}
