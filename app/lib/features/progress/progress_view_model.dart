import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';
import 'package:tok_domain/tok_domain.dart';

import '../repertoire/repertoire_view_model.dart';
import '../services.dart';

@immutable
class ProgressState {
  const ProgressState({
    required this.pieces,
    required this.week,
    this.last,
    this.damaged = const [],
  });

  /// Le dernier joué d'abord, puis les plus avancés.
  final List<Shelving> pieces;
  final List<(DateTime, Duration)> week;
  final Shelving? last;

  /// Les fichiers illisibles que Tok a mis de côté.
  final List<String> damaged;

  int get engraved => pieces.fold(0, (n, m) => n + m.disc.engraved);
  Duration get total => week.fold(Duration.zero, (t, j) => t + j.$2);
  bool get empty => engraved == 0 && total == Duration.zero;
}

/// Relu à chaque visite : on vient souvent de jouer.
final progressProvider = AsyncNotifierProvider.autoDispose<ProgressViewModel, ProgressState>(
  ProgressViewModel.new,
);

class ProgressViewModel extends AsyncNotifier<ProgressState> {
  @override
  Future<ProgressState> build() async {
    final repository = ref.read(progressRepositoryProvider);
    final pieces = await ref.read(listRepertoireProvider)();
    final playTime = await repository.playTime();
    final id = await repository.lastPiece();
    final last = pieces.where((m) => m.card.id == id).firstOrNull;
    int rank(Shelving m) => m == last ? 1 << 20 : m.disc.engraved;
    return ProgressState(
      pieces: [...pieces]..sort((a, b) => rank(b) - rank(a)),
      week: playTime.week(ref.read(calendarProvider).today),
      last: last,
      damaged: repository.damaged,
    );
  }

  /// Ouvre un morceau à son premier passage non gravé.
  Future<void> open(Shelving piece) =>
      ref.read(repertoireProvider.notifier).openIndex(piece.card.id);
}
