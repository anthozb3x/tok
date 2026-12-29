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

  /// The last one played first, then the most advanced.
  final List<Shelving> pieces;
  final List<(DateTime, Duration)> week;
  final Shelving? last;

  /// The unreadable files Tok has set aside.
  final List<String> damaged;

  int get engraved => pieces.fold(0, (n, m) => n + m.disc.engraved);
  Duration get total => week.fold(Duration.zero, (t, j) => t + j.$2);
  bool get empty => engraved == 0 && total == Duration.zero;
}

/// Read again on every visit: we have often just played.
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

  /// Opens a piece at its first passage not engraved yet.
  Future<void> open(Shelving piece) =>
      ref.read(repertoireProvider.notifier).openIndex(piece.card.id);
}
