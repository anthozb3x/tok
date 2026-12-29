import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_domain/tok_domain.dart';

import '../services.dart';
import 'settings_view_model.dart';

final soundProvider = NotifierProvider<SoundViewModel, SoundState>(SoundViewModel.new);

/// Whether Tok can be heard, and where.
class SoundViewModel extends Notifier<SoundState> {
  @override
  SoundState build() => ref.watch(soundPreparationProvider).value ?? SoundState.ready;

  List<String> get _outputs => ref.read(soundOutputProvider).outputs;
  bool get hasOutputs => _outputs.isNotEmpty;

  /// The next audio output, then the system's.
  void changeOutput() {
    final outputs = _outputs;
    ref.read(settingsProvider.notifier).change((r) => r.nextOutput(outputs));
  }
}
