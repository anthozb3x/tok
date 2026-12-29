import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import '../../version.dart';
import '../welcome/welcome_view_model.dart';
import '../keyboard/keyboard_view_model.dart';
import '../language.dart';
import '../navigation/navigation_view_model.dart';
import '../services.dart';
import '../texts.dart';
import 'update_view_model.dart';
import 'settings_view_model.dart';
import 'latency_view_model.dart';

/// The settings: screens 23 to 26.
class SettingsView extends ConsumerWidget {
  const SettingsView({super.key, required this.page});

  final SettingsPage page;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TokScreen(
    title: tr('Settings, {0}', [tr(page.title)]),
    header: const TokHeader(tab: Tab.settings),
    top: 112,
    content: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 60,
      children: [
        SettingsMenu(
          title: tr('Settings'),
          pages: [for (final p in SettingsPage.values) tr(p.title)],
          open: page.index,
          onChoice: (i) =>
              ref.read(navigationProvider.notifier).go(SettingsLocation(SettingsPage.values[i])),
        ),
        TokCard(
          width: 830,
          margins: TokCard.narrow,
          content: SettingsList(
            lines: switch (page) {
              SettingsPage.keyboard => _keyboard(ref),
              SettingsPage.sound => _sound(ref),
              SettingsPage.game => _game(ref, still: MediaQuery.disableAnimationsOf(context)),
              SettingsPage.about => _about(ref),
            },
          ),
        ),
      ],
    ),
    piano: const WalkingPiano(size: 206),
  );
}

Widget _button(String text, VoidCallback? action) =>
    TokButton(text, style: TokButtonStyle.full, action: action);

SettingLine _toggle(
  String title,
  String hint, {
  required bool active,
  required ValueChanged<bool> onChange,
}) => SettingLine(
  title: title,
  hint: hint,
  control: Toggle(name: title, active: active, onChange: onChange),
);

List<Widget> _keyboard(WidgetRef ref) {
  final settings = ref.watch(settingsProvider);
  final vm = ref.read(settingsProvider.notifier);
  final keyboards = ref.watch(keyboardsProvider);
  final welcome = ref.read(welcomeProvider.notifier);
  final names = spokenNames(settings);
  final KeyboardRange(:low, :high, :keys) = settings.range;
  return [
    SettingLine(
      title: tr('MIDI keyboard'),
      hint: keyboards.active == null
          ? tr('Nothing is plugged in')
          : tr('{0}, over USB', [keyboards.active!.name]),
      control: _button(
        tr('Change'),
        keyboards.keyboards.length > 1
            ? ref.read(keyboardsProvider.notifier).change
            : () => welcome.redo(Stage.plugIn),
      ),
    ),
    SettingLine(
      title: tr('Keys'),
      hint: tr('{0}, from low {1} to high {2}', [keys, low.name(names), high.name(names)]),
      control: _button(tr('Set it up again'), () => welcome.redo(Stage.low)),
    ),
    _toggle(
      tr('PC keyboard'),
      tr('Play with the A to ; keys when nothing is plugged in'),
      active: settings.pcKeyboard,
      onChange: (v) => vm.change((r) => r.copy(pcKeyboard: v)),
    ),
    SettingLine(
      title: tr('Latency'),
      hint: switch (ref.watch(latencyProvider)) {
        UnknownLatency() => tr('Play a key, I measure the time before the sound'),
        ExpectedLatency() => tr('I’m listening. Play a key.'),
        MeasuredLatency(:final duration) => tr('{0} ms in Tok, before your sound card', [
          (duration.inMicroseconds / 1000).ceil(),
        ]),
      },
      control: _button(tr('Measure'), ref.read(latencyProvider.notifier).measure),
    ),
  ];
}

List<Widget> _sound(WidgetRef ref) {
  final settings = ref.watch(settingsProvider);
  final vm = ref.read(settingsProvider.notifier);
  final breakdown = ref.watch(soundPreparationProvider).value?.message ?? '';
  final outputs = ref.read(soundOutputProvider).outputs;
  return [
    SettingLine(
      title: tr('Who makes the sound?'),
      hint: tr('Choose your piano if it already sounds good'),
      control: SegmentedChoice(
        name: tr('Source of the sound'),
        choice: ['Tok', tr('My piano')],
        active: settings.tokSound ? 0 : 1,
        onChoice: (i) => vm.change((r) => r.copy(tokSound: i == 0)),
      ),
    ),
    SettingLine(
      title: tr('Grand piano'),
      hint: breakdown.isEmpty ? tr('Yamaha C5, light version') : tr(breakdown),
    ),
    SettingLine(
      title: tr('Volume'),
      control: TokCursor(
        name: tr('Volume'),
        value: settings.volume,
        onChange: (v) => vm.change((r) => r.copy(volume: v)),
      ),
    ),
    _toggle(
      tr('Metronome'),
      tr('A click on every beat'),
      active: settings.metronome,
      onChange: (v) => vm.change((r) => r.copy(metronome: v)),
    ),
    SettingLine(
      title: tr('Output'),
      hint: tr('Headphones or speakers'),
      control: TokButton(
        settings.output ?? tr('The system’s'),
        action: outputs.isEmpty ? null : () => vm.change((r) => r.nextOutput(outputs)),
      ),
    ),
  ];
}

List<Widget> _game(WidgetRef ref, {required bool still}) {
  final settings = ref.watch(settingsProvider);
  final vm = ref.read(settingsProvider.notifier);
  const tempos = [50, 70, 100];
  return [
    SettingLine(
      title: tr('Note names'),
      hint: tr('Written on the keys and the notes'),
      control: SegmentedChoice(
        name: tr('Note names'),
        choice: [tr('do re mi'), 'C D E', tr('None')],
        active: settings.names.index,
        onChoice: (i) => vm.change((r) => r.copy(names: NoteNames.values[i])),
      ),
    ),
    SettingLine(
      title: tr('Starting tempo'),
      hint: tr('For every new piece you open'),
      control: SegmentedChoice(
        name: tr('Starting tempo'),
        choice: [for (final t in tempos) percent(t)],
        active: tempos.indexOf(settings.startTempo.percent),
        onChoice: (i) => vm.change((r) => r.copy(startTempo: Speed(tempos[i]))),
      ),
    ),
    _toggle(
      tr('Count-in'),
      tr('One empty measure, when the music does not wait'),
      active: settings.countIn,
      onChange: (v) => vm.change((r) => r.copy(countIn: v)),
    ),
    _toggle(
      tr('Wait for me'),
      tr('When learning, the music stops until the note is played'),
      active: settings.wait,
      onChange: (v) => vm.change((r) => r.copy(wait: v)),
    ),
    _toggle(
      tr('Take at tempo'),
      tr('The music no longer waits: every note is played on time'),
      active: settings.takeAtTempo,
      onChange: (v) => vm.change((r) => r.copy(takeAtTempo: v)),
    ),
    _toggle(
      tr('Reduced motion'),
      tr('The piano stays seated, notes no longer slide'),
      active: still,
      onChange: (v) => vm.change((r) => r.copy(reducedMotion: v)),
    ),
  ];
}

List<Widget> _update(WidgetRef ref) {
  final state = ref.watch(updateVmProvider);
  final vm = ref.read(updateVmProvider.notifier);
  final newVersion = state.newVersion;
  final progress = state.progress;
  return [
    if (newVersion != null)
      SettingLine(
        title: tr('Version {0}', [newVersion.version]),
        hint: progress != null
            ? tr('{0}%. Tok will close, then open again on its own', [(progress * 100).round()])
            : state.message ?? tr('Your pieces, takes and settings stay'),
        control: progress != null
            ? TokButton(tr('Cancel'), action: vm.cancel)
            : _button(tr('Update'), vm.update),
      ),
    if (vm.possible)
      _toggle(
        tr('Updates'),
        tr('At launch, ask GitHub whether there is a new version'),
        active: ref.watch(settingsProvider).checkForUpdates,
        onChange: (v) =>
            ref.read(settingsProvider.notifier).change((r) => r.copy(checkForUpdates: v)),
      ),
  ];
}

SettingLine _language(WidgetRef ref) => SettingLine(
  title: tr('Language'),
  hint: tr('Of the whole app'),
  control: SegmentedChoice(
    name: tr('Language'),
    // Each language is written in itself.
    choice: const ['Français', 'English'],
    active: spokenLanguage(ref.watch(settingsProvider)).index,
    onChoice: (i) => ref.read(settingsProvider.notifier).speak(Language.values[i]),
  ),
);

List<Widget> _about(WidgetRef ref) {
  final opener = ref.read(openerProvider);
  return [
    ..._update(ref),
    _language(ref),
    SettingLine(
      title: 'Tok',
      hint: tr('Version {0}. Open source, no account and no server', [tokVersion]),
      control: _button(tr('See the code'), () => opener.address(sourceCodeUrl)),
    ),
    SettingLine(
      title: tr('Your data'),
      hint: tr('Pieces and takes stay in a folder on your PC'),
      control: TokButton(
        tr('Open the folder'),
        action: () => opener.folder(ref.read(pieceRepositoryProvider).folder),
      ),
    ),
    SettingLine(
      title: tr('Credits'),
      hint: tr('Salamander piano by Alexander Holm, CC-BY 3.0. Verovio, LGPLv3. homr, AGPL-3.0'),
    ),
    SettingLine(
      title: tr('Licenses'),
      hint: tr('Everything shipped with Tok, and who we owe it to'),
      control: TokButton(
        tr('Read it all'),
        action: () => ref.read(navigationProvider.notifier).go(const LicensesLocation()),
      ),
    ),
  ];
}
