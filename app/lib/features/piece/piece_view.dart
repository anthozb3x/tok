import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';

import '../review/review_view_model.dart';
import '../navigation/navigation_view_model.dart';
import '../settings/settings_view_model.dart';
import 'pause_view.dart';
import 'playing_view.dart';
import 'book_view.dart';
import 'piece_state.dart';
import 'piece_view_model.dart';

/// L'onglet « Morceau ». Toutes les phases partagent un seul `EcranTok` : le clavier zoome
/// et l'écran passe en encre sans coupure.
class PieceView extends ConsumerStatefulWidget {
  const PieceView({super.key});

  @override
  ConsumerState<PieceView> createState() => _PieceViewState();
}

class _PieceViewState extends ConsumerState<PieceView> with SingleTickerProviderStateMixin {
  late final Ticker _images = createTicker((_) => setState(_vm.advance));

  PieceViewModel get _vm => ref.read(pieceProvider.notifier);

  @override
  void dispose() {
    _images.dispose();
    super.dispose();
  }

  void _animate({required bool playing}) {
    if (playing == _images.isActive) return;
    playing ? _images.start() : _images.stop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pieceProvider);
    _animate(
      playing: switch (state) {
        LoadedPiece(phase: Playing(finished: false)) => true,
        _ => false,
      },
    );
    return switch (state) {
      NoPiece(:final notFound) => _empty(notFound: notFound),
      final LoadedPiece loaded => _phase(loaded),
    };
  }

  TokScreen _phase(LoadedPiece loaded) => switch (loaded.phase) {
    AtBook() => book(loaded, _vm, verify: () => _verify(loaded), offKeyboard: _offKeyboard(loaded)),
    final Playing game => _game(loaded, game),
    final Paused p => pause(loaded, p, _vm),
    final AtSummary b => summary(loaded, b, _vm, verify: () => _verify(loaded)),
    final EngravedTake g => engraved(loaded, g, _vm),
    AllEngraved() => allEngraved(loaded, _vm, otherPiece: _atRepertoire),
  };

  int _offKeyboard(LoadedPiece loaded) => ref
      .watch(settingsProvider.select((r) => r.range))
      .missing(loaded.piece.notesOf(loaded.passage).where((n) => loaded.hands.includes(n.hand)));

  TokScreen _game(LoadedPiece loaded, Playing game) {
    final view = GameView(
      loaded,
      game,
      _vm,
      names: ref.watch(settingsProvider.select((r) => r.names)),
      span: Ambience.de(context).span,
    );
    final still = MediaQuery.disableAnimationsOf(context);
    final position = _vm.position;
    return view.screen(position: still ? view.withoutSliding(position) : position);
  }

  void _verify(LoadedPiece loaded) =>
      ref.read(reviewProvider.notifier).open(loaded.desk.open.id, measure: loaded.doubt?.measure);

  void _atRepertoire() => ref.read(navigationProvider.notifier).go(const RepertoireLocation());

  TokScreen _empty({required bool notFound}) => TokScreen(
    title: 'Aucun morceau ouvert',
    header: const TokHeader(tab: Tab.piece),
    top: 116,
    content: ScreenTitle(
      notFound ? 'Il n’est plus là.' : 'Rien sur le pupitre.',
      phrase: notFound
          ? 'Je n’arrive pas à ouvrir ce morceau. Choisis-en un autre.'
          : 'Choisis un morceau dans ton répertoire.',
    ),
    piano: const WalkingPiano(pose: PianoPose.asleep),
    labels: [KeyLabel(pianoKey: 67, text: 'Choisir un morceau', main: true, action: _atRepertoire)],
  );
}
