import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_domain/tok_domain.dart' hide Gesture;

import '../piece/piece_view_model.dart';
import '../navigation/navigation_view_model.dart';
import '../services.dart';
import 'repertoire_state.dart';

final repertoireProvider = NotifierProvider<RepertoireViewModel, RepertoireState>(
  RepertoireViewModel.new,
);

class RepertoireViewModel extends Notifier<RepertoireState> {
  @override
  RepertoireState build() {
    Future.microtask(refresh);
    return const RepertoireState();
  }

  /// Reads the folder again. The chosen piece stays chosen, or [choose] becomes it.
  Future<void> refresh({PieceId? choose}) async {
    final wanted = choose ?? state.current?.card.id;
    final pieces = await ref.read(listRepertoireProvider)();
    if (!ref.mounted) return;
    final rank = pieces.indexWhere((m) => m.card.id == wanted);
    state = RepertoireState(
      pieces: pieces,
      damaged: ref.read(progressRepositoryProvider).damaged.isNotEmpty,
      chosen: rank >= 0 ? rank : state.chosen.clamp(0, pieces.isEmpty ? 0 : pieces.length - 1),
    );
  }

  void next() => _advance(1);
  void previous() => _advance(-1);

  void _advance(int steps) {
    final number = state.pieces?.length ?? 0;
    if (number > 0) state = state.copy(chosen: (state.chosen + steps) % number);
  }

  /// Touching a sleeve chooses it. Touching it again opens it.
  void touch(int rank) {
    if (rank == state.chosen) {
      open();
    } else {
      state = state.copy(chosen: rank);
    }
  }

  Future<void> open({int? passage}) async {
    final id = state.current?.card.id;
    if (id != null) await openIndex(id, passage: passage);
  }

  Future<void> openIndex(PieceId id, {int? passage}) async {
    await ref.read(pieceProvider.notifier).open(id, passage: passage);
    ref.read(navigationProvider.notifier).go(const PieceLocation());
  }

  Future<void> tryOde() async {
    await ref.read(pieceRepositoryProvider).installExamples(still: true);
    await refresh();
    await open();
  }

  // Rename and delete.

  void rename() {
    final card = state.current?.card;
    if (card == null) return;
    state = state.copy(gesture: Gesture.rename, title: card.title, composer: card.composer);
  }

  void writeTitle(String title) => state = state.copy(title: title);
  void writeComposer(String name) => state = state.copy(composer: name);
  void askToDelete() => state = state.copy(gesture: Gesture.delete);
  void cancel() => state = state.copy(gesture: Gesture.browse);

  Future<void> keepName() async {
    final card = state.current?.card;
    if (card == null) return;
    final title = state.title.trim();
    await ref
        .read(pieceRepositoryProvider)
        .rename(
          card.id,
          title: title.isEmpty ? card.title : title,
          composer: state.composer.trim(),
        );
    await refresh();
  }

  Future<void> delete() async {
    final id = state.current?.card.id;
    if (id == null) return;
    ref.read(pieceProvider.notifier).forget(id);
    await ref.read(deletePieceProvider)(id);
    await refresh();
  }
}
