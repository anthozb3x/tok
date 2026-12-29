import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import '../keyboard/keyboard_view_model.dart';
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
      Stage.low || Stage.high => _adjust(header, vm, state, Ambience.de(context).span),
    };
  }
}

TokScreen _welcome(TokHeader header, WelcomeViewModel vm) => simpleScreen(
  name: 'Bienvenue',
  header: header,
  top: 132,
  title: const ScreenTitle(
    'Apprends un vrai morceau.',
    size: 112,
    phrase: 'Passage par passage, sur ton clavier. Moi, je marche au tempo.',
  ),
  piano: const WalkingPiano(pose: PianoPose.walking, size: 500),
  pianoCentered: true,
  labels: [
    KeyLabel(pianoKey: 48, text: 'Aller au répertoire', action: vm.complete),
    KeyLabel(pianoKey: 83, text: 'Commencer', main: true, action: vm.begin),
  ],
);

TokScreen _plugIn(TokHeader header, WelcomeViewModel vm, MidiKeyboard? active) => simpleScreen(
  name: 'Brancher le clavier',
  header: header,
  space: 4,
  title: ScreenTitle(
    active == null ? 'Branche ton piano.' : 'Je l’ai trouvé.',
    phrase: active == null ? 'En USB, je le trouve tout seul.' : '${active.name} est prêt.',
  ),
  details: [DrawnTake(direction: Axis.vertical, unplugged: active == null)],
  piano: WalkingPiano(pose: active == null ? PianoPose.asleep : PianoPose.waiting),
  keyboard: PlayerKeyboard(off: active == null),
  labels: [
    KeyLabel(pianoKey: 50, text: 'Jouer sans clavier', action: vm.complete),
    KeyLabel(
      pianoKey: 83,
      text: 'C’est branché',
      main: true,
      // Without a keyboard there is nothing to set up: the label waits.
      action: active == null ? null : vm.adjust,
    ),
  ],
);

TokScreen _adjust(TokHeader header, WelcomeViewModel vm, WelcomeState state, KeySpan span) {
  final low = state.low;
  return simpleScreen(
    name: 'Régler le clavier',
    header: header,
    title: low == null
        ? const ScreenTitle(
            'Joue la plus grave.',
            phrase:
                'La première touche, tout à gauche. Ensuite, ce sera la plus aiguë.\n'
                'Comme ça, je sais combien de touches tu as.',
          )
        : ScreenTitle(
            'Et la plus aiguë ?',
            phrase: state.tooShort
                ? 'Celle-là est trop près de l’autre. Joue la dernière touche, tout à droite.'
                : 'La plus grave, c’est un ${low.name()}. '
                      'Maintenant, joue la dernière touche à droite.\n'
                      'Comme ça, je sais combien de touches tu as.',
          ),
    piano: const WalkingPiano(),
    pianoCentered: true,
    freeKeyboard: true,
    keyboard: PlayerKeyboard(
      states: low == null
          ? {span.first: PianoKeyState.toPlay}
          : {low.midi: PianoKeyState.toPlay, span.last: PianoKeyState.wrong},
    ),
    labels: [KeyLabel(pianoKey: 83, text: 'Passer le réglage', action: vm.complete)],
  );
}
