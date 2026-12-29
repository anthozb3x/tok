import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_domain/tok_domain.dart';

import '../services.dart';
import 'piece_state.dart';
import 'piece_view_model.dart';

final guideProvider = NotifierProvider<GuideViewModel, PassageStep?>(GuideViewModel.new);

/// "Guide me": chains the steps of a piece. Its state is the step about to start on its own,
/// or `null`.
class GuideViewModel extends Notifier<PassageStep?> {
  /// The time to read the score before the next step.
  static const pace = Duration(seconds: 3);

  /// Longer than that without a frame, the user was on another screen.
  static const _away = Duration(seconds: 1);

  final _heard = <(PieceId, int)>{};
  Duration _since = Duration.zero;
  Duration _lastFrame = Duration.zero;

  @override
  PassageStep? build() => null;

  PieceViewModel get _piece => ref.read(pieceProvider.notifier);
  LoadedPiece? get _loaded => switch (ref.read(pieceProvider)) {
    final LoadedPiece loaded => loaded,
    _ => null,
  };

  static Guide _guideOf(LoadedPiece loaded) => Guide(loaded.piece, loaded.desk.disc);
  static PassageStep _here(LoadedPiece loaded) => (passage: loaded.number, hands: loaded.hands);

  void begin() {
    if (_loaded case final loaded?) _go(loaded, _guideOf(loaded).first);
  }

  /// To the next step, whether this one is done or not.
  void carryOn() {
    if (_loaded case final loaded?) _go(loaded, _guideOf(loaded).after(_here(loaded)));
  }

  void stay() {
    state = null;
    _piece.endGuide();
  }

  void _go(LoadedPiece loaded, PassageStep? step) {
    state = null;
    if (step == null) {
      _piece.endGuide(loaded.desk.disc.complete ? const AllEngraved() : const AtBook());
      return;
    }
    // The first time on a passage, Tok plays it.
    final fresh =
        loaded.desk.disc.take(step.passage) == null &&
        _heard.add((loaded.desk.open.id, step.passage));
    _piece.startStep(step, listenFirst: fresh);
  }

  /// Called by the view on every frame.
  void advance() {
    final loaded = _loaded;
    if (loaded == null || !loaded.guided) return;
    final now = ref.read(clockProvider).now;
    if (now - _lastFrame > _away) _since = now;
    _lastFrame = now;
    switch (loaded.phase) {
      case Playing(mode: Mode.listen, finished: true):
        _piece.take();
      case EngravedTake() when state == null:
        _since = now;
        state = _guideOf(loaded).after(_here(loaded));
        if (state == null) _go(loaded, null);
      case EngravedTake() when now - _since >= pace:
        _go(loaded, state);
      case _:
    }
  }
}
