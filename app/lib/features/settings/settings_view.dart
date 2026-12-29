import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tok_design/tok_design.dart';
import 'package:tok_domain/tok_domain.dart' hide Groove;

import '../../version.dart';
import '../welcome/welcome_view_model.dart';
import '../keyboard/keyboard_view_model.dart';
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
    title: 'Réglages, ${page.title}',
    header: const TokHeader(tab: Tab.settings),
    top: 112,
    content: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 60,
      children: [
        SettingsMenu(
          title: 'Réglages',
          pages: [for (final p in SettingsPage.values) p.title],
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
  review: Toggle(name: title, active: active, onChange: onChange),
);

List<Widget> _keyboard(WidgetRef ref) {
  final settings = ref.watch(settingsProvider);
  final vm = ref.read(settingsProvider.notifier);
  final keyboards = ref.watch(keyboardsProvider);
  final welcome = ref.read(welcomeProvider.notifier);
  final KeyboardRange(:low, :high, :keys) = settings.range;
  return [
    SettingLine(
      title: 'Clavier MIDI',
      hint: keyboards.active == null ? 'Rien n’est branché' : '${keyboards.active!.name}, en USB',
      review: _button(
        'Changer',
        keyboards.keyboards.length > 1
            ? ref.read(keyboardsProvider.notifier).change
            : () => welcome.redo(Stage.plugIn),
      ),
    ),
    SettingLine(
      title: 'Touches',
      hint: '$keys, du ${low.name()} grave au ${high.name()} aigu',
      review: _button('Refaire le réglage', () => welcome.redo(Stage.low)),
    ),
    _toggle(
      'Clavier du PC',
      'Jouer avec les touches Q à M quand rien n’est branché',
      active: settings.pcKeyboard,
      onChange: (v) => vm.change((r) => r.copy(pcKeyboard: v)),
    ),
    SettingLine(
      title: 'Retard',
      hint: switch (ref.watch(latencyProvider)) {
        UnknownLatency() => 'Joue une touche, je mesure le temps avant le son',
        ExpectedLatency() => 'Je t’écoute. Joue une touche.',
        MeasuredLatency(:final duration) =>
          '${(duration.inMicroseconds / 1000).ceil()} ms dans Tok, avant ta carte son',
      },
      review: _button('Mesurer', ref.read(latencyProvider.notifier).measure),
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
      title: 'Qui fait le son ?',
      hint: 'Choisis ton piano s’il a déjà un bon son',
      review: SegmentedChoice(
        name: 'Source du son',
        choice: const ['Tok', 'Mon piano'],
        active: settings.tokSound ? 0 : 1,
        onChoice: (i) => vm.change((r) => r.copy(tokSound: i == 0)),
      ),
    ),
    SettingLine(
      title: 'Piano à queue',
      hint: breakdown.isEmpty ? 'Yamaha C5, version légère' : breakdown,
    ),
    SettingLine(
      title: 'Volume',
      review: TokCursor(
        name: 'Volume',
        value: settings.volume,
        onChange: (v) => vm.change((r) => r.copy(volume: v)),
      ),
    ),
    _toggle(
      'Métronome',
      'Un clic à chaque temps',
      active: settings.metronome,
      onChange: (v) => vm.change((r) => r.copy(metronome: v)),
    ),
    SettingLine(
      title: 'Sortie',
      hint: 'Casque ou haut-parleurs',
      review: TokButton(
        settings.output ?? 'Celle du système',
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
      title: 'Nom des notes',
      hint: 'Écrit sur les touches et les notes',
      review: SegmentedChoice(
        name: 'Nom des notes',
        choice: const ['do ré mi', 'C D E', 'Aucun'],
        active: settings.names.index,
        onChoice: (i) => vm.change((r) => r.copy(names: NoteNames.values[i])),
      ),
    ),
    SettingLine(
      title: 'Tempo de départ',
      hint: 'Pour chaque nouveau morceau ouvert',
      review: SegmentedChoice(
        name: 'Tempo de départ',
        choice: [for (final t in tempos) percent(t)],
        active: tempos.indexOf(settings.startTempo.percent),
        onChoice: (i) => vm.change((r) => r.copy(startTempo: Speed(tempos[i]))),
      ),
    ),
    _toggle(
      'Décompte',
      'Une mesure pour rien, quand la musique n’attend pas',
      active: settings.countIn,
      onChange: (v) => vm.change((r) => r.copy(countIn: v)),
    ),
    _toggle(
      'M’attendre',
      'Pour apprendre, la partition s’arrête tant que la note n’est pas jouée',
      active: settings.wait,
      onChange: (v) => vm.change((r) => r.copy(wait: v)),
    ),
    _toggle(
      'Prise au tempo',
      'La musique n’attend plus : chaque note se joue à son heure',
      active: settings.takeAtTempo,
      onChange: (v) => vm.change((r) => r.copy(takeAtTempo: v)),
    ),
    _toggle(
      'Moins d’animations',
      'Le piano reste assis, les notes ne glissent plus',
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
        title: 'Version ${newVersion.version}',
        hint: progress != null
            ? '${(progress * 100).round()} %. Tok se fermera, puis se rouvrira tout seul'
            : state.message ?? 'Tes morceaux, tes prises et tes réglages restent',
        review: progress != null
            ? TokButton('Annuler', action: vm.cancel)
            : _button('Mettre à jour', vm.update),
      ),
    if (vm.possible)
      _toggle(
        'Mises à jour',
        'Au lancement, demander à GitHub s’il y a une nouvelle version',
        active: ref.watch(settingsProvider).checkForUpdates,
        onChange: (v) =>
            ref.read(settingsProvider.notifier).change((r) => r.copy(checkForUpdates: v)),
      ),
  ];
}

List<Widget> _about(WidgetRef ref) {
  final opener = ref.read(openerProvider);
  return [
    ..._update(ref),
    SettingLine(
      title: 'Tok',
      hint: 'Version $tokVersion. Open source, sans compte et sans serveur',
      review: _button('Voir le code', () => opener.address(sourceCodeUrl)),
    ),
    SettingLine(
      title: 'Tes données',
      hint: 'Morceaux et prises restent dans un dossier sur ton PC',
      review: TokButton(
        'Ouvrir le dossier',
        action: () => opener.folder(ref.read(pieceRepositoryProvider).folder),
      ),
    ),
    const SettingLine(
      title: 'Son du piano',
      hint: 'Salamander Grand Piano, par Alexander Holm, CC-BY 3.0',
    ),
    const SettingLine(
      title: 'Partitions et photos',
      hint: 'Verovio, LGPLv3, et homr, AGPL-3.0, dans un module à part',
    ),
    SettingLine(
      title: 'Licences',
      hint: 'Tout ce qui est livré avec Tok, et à qui on le doit',
      review: TokButton(
        'Tout lire',
        action: () => ref.read(navigationProvider.notifier).go(const LicensesLocation()),
      ),
    ),
  ];
}
