import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_domain/tok_domain.dart';

import '../settings/settings_view_model.dart';
import '../services.dart';

/// The computer's MIDI keyboards, and the one Tok listens to.
class KeyboardsState {
  const KeyboardsState({this.active, this.keyboards = const []});
  final MidiKeyboard? active;
  final List<MidiKeyboard> keyboards;
}

final keyboardsProvider = NotifierProvider<KeyboardViewModel, KeyboardsState>(
  KeyboardViewModel.new,
);

class KeyboardViewModel extends Notifier<KeyboardsState> {
  @override
  KeyboardsState build() {
    final subscription = _take.events.listen((_) => state = _read());
    ref.onDispose(subscription.cancel);
    return _read();
  }

  MidiInput get _take => ref.read(midiInputProvider);
  KeyboardsState _read() => KeyboardsState(active: _take.active, keyboards: _take.keyboards);

  /// Moves to the next keyboard and remembers it.
  Future<void> change() async {
    final keyboards = _take.keyboards;
    if (keyboards.isEmpty) return;
    final rank = keyboards.indexWhere((c) => c == _take.active);
    final next = keyboards[(rank + 1) % keyboards.length];
    await _take.choose(next);
    ref.read(settingsProvider.notifier).change((r) => r.copy(keyboard: next.id));
    state = _read();
  }
}
