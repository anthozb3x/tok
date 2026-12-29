import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import '../keyboard/keyboard_view_model.dart';
import '../language.dart';
import '../settings/settings_view_model.dart';
import '../simple_screen.dart';
import 'welcome_view_model.dart';

/// The first launch: screens 01 to 03.
class WelcomeView extends ConsumerWidget {
  const WelcomeView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(welcomeProvider);
    final vm = ref.read(welcomeProvider.notifier);
    final active = ref.watch(keyboardsProvider).active;
    final header = TokHeader(
      navigation: false,
      keyboardStatus: active == null ? KeyboardStatus.none : KeyboardStatus.found,
    );
    return switch (state.stage) {
      Stage.welcome => _welcome(header, vm),
      Stage.plugIn => _plugIn(header, vm, active),
      Stage.low || Stage.high => _adjust(
        header,
        vm,
        state,
        Ambience.of(context).span,
        ref.watch(settingsProvider.select(spokenNames)),
      ),
    };
  }
}

TokScreen _welcome(TokHeader header, WelcomeViewModel vm) => simpleScreen(
  name: tr('Welcome'),
  header: header,
  top: 132,
  title: ScreenTitle(
    tr('Learn a real piece.'),
    size: 112,
    phrase: tr('Passage by passage, on your keyboard. Me, I walk to the beat.'),
  ),
  piano: const WalkingPiano(pose: PianoPose.walking, size: 500),
  pianoCentered: true,
  labels: [
    KeyLabel(pianoKey: 48, text: tr('Go to the repertoire'), action: vm.complete),
    KeyLabel(pianoKey: 83, text: tr('Start'), main: true, action: vm.begin),
  ],
);

TokScreen _plugIn(TokHeader header, WelcomeViewModel vm, MidiKeyboard? active) => simpleScreen(
  name: tr('Plug in the keyboard'),
  header: header,
  space: 4,
  title: ScreenTitle(
    active == null ? tr('Plug in your piano.') : tr('I found it.'),
    phrase: active == null
        ? tr('Over USB, I find it on my own.')
        : tr('{0} is ready.', [active.name]),
  ),
  details: [DrawnTake(direction: Axis.vertical, unplugged: active == null)],
  piano: WalkingPiano(pose: active == null ? PianoPose.asleep : PianoPose.waiting),
  keyboard: PlayerKeyboard(off: active == null),
  labels: [
    KeyLabel(pianoKey: 50, text: tr('Play without a keyboard'), action: vm.complete),
    KeyLabel(
      pianoKey: 83,
      text: tr('It’s plugged in'),
      main: true,
      // Without a keyboard there is nothing to set up: the label waits.
      action: active == null ? null : vm.adjust,
    ),
  ],
);

TokScreen _adjust(
  TokHeader header,
  WelcomeViewModel vm,
  WelcomeState state,
  KeySpan span,
  NoteNames names,
) {
  final low = state.low;
  return simpleScreen(
    name: tr('Set up the keyboard'),
    header: header,
    title: low == null
        ? ScreenTitle(
            tr('Play the lowest key.'),
            phrase: tr(
              'The first key, all the way to the left. Next will be the highest one.\nThat way, I know how many keys you have.',
            ),
          )
        : ScreenTitle(
            tr('And the highest one?'),
            phrase: state.tooShort
                ? tr(
                    'That one is too close to the other. Play the last key, all the way to the right.',
                  )
                : tr(
                    'The lowest one is {0}. Now, play the last key on the right.\nThat way, I know how many keys you have.',
                    [low.name(names)],
                  ),
          ),
    piano: const WalkingPiano(),
    pianoCentered: true,
    freeKeyboard: true,
    keyboard: PlayerKeyboard(
      states: low == null
          ? {span.first: PianoKeyState.toPlay}
          : {low.midi: PianoKeyState.toPlay, span.last: PianoKeyState.wrong},
    ),
    labels: [KeyLabel(pianoKey: 83, text: tr('Skip the setup'), action: vm.complete)],
  );
}
