import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';

import '../review/review_view_model.dart';
import '../language.dart';
import '../navigation/navigation_view_model.dart';
import '../settings/settings_view_model.dart';
import 'pause_view.dart';
import 'playing_view.dart';
import 'book_view.dart';
import 'guide_view_model.dart';
import 'piece_state.dart';
import 'piece_view_model.dart';

/// The "Piece" tab. Every phase shares a single `TokScreen`: the keyboard zooms and the screen
/// turns to ink without a cut.
class PieceView extends ConsumerStatefulWidget {
  const PieceView({super.key});

  @override
  ConsumerState<PieceView> createState() => _PieceViewState();
}

class _PieceViewState extends ConsumerState<PieceView> with SingleTickerProviderStateMixin {
  late final Ticker _images = createTicker(
    (_) => setState(() {
      _vm.advance();
      _guide.advance();
    }),
  );

  PieceViewModel get _vm => ref.read(pieceProvider.notifier);
  GuideViewModel get _guide => ref.read(guideProvider.notifier);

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
        // The next step starts on its own.
        LoadedPiece(guided: true, phase: Playing() || EngravedTake()) => true,
        _ => false,
      },
    );
    return switch (state) {
      NoPiece(:final notFound) => _empty(notFound: notFound),
      final LoadedPiece loaded => _phase(loaded),
    };
  }

  TokScreen _phase(LoadedPiece loaded) => switch (loaded.phase) {
    AtBook() => book(
      loaded,
      _vm,
      guide: _guide.begin,
      verify: () => _verify(loaded),
      offKeyboard: _offKeyboard(loaded),
    ),
    final Playing game => _game(loaded, game),
    final Paused p => pause(loaded, p, _vm),
    final AtSummary b => summary(
      loaded,
      b,
      _vm,
      verify: () => _verify(loaded),
      skip: loaded.guided ? _guide.carryOn : null,
    ),
    final EngravedTake g => engraved(loaded, g, _vm, _guide, next: ref.watch(guideProvider)),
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
      spoken: ref.watch(settingsProvider.select(spokenNames)),
      span: Ambience.of(context).span,
    );
    final still = MediaQuery.disableAnimationsOf(context);
    final position = _vm.position;
    return view.screen(position: still ? view.withoutSliding(position) : position);
  }

  void _verify(LoadedPiece loaded) =>
      ref.read(reviewProvider.notifier).open(loaded.desk.open.id, measure: loaded.doubt?.measure);

  void _atRepertoire() => ref.read(navigationProvider.notifier).go(const RepertoireLocation());

  TokScreen _empty({required bool notFound}) => TokScreen(
    title: tr('No piece open'),
    header: const TokHeader(tab: Tab.piece),
    top: 116,
    content: ScreenTitle(
      notFound ? tr('It’s no longer there.') : tr('Nothing on the stand.'),
      phrase: notFound
          ? tr('I can’t open this piece. Choose another one.')
          : tr('Choose a piece in your repertoire.'),
    ),
    piano: const WalkingPiano(pose: PianoPose.asleep),
    labels: [KeyLabel(pianoKey: 67, text: tr('Choose a piece'), main: true, action: _atRepertoire)],
  );
}
