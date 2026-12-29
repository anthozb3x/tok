import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';

import '../base/inking.dart';
import '../base/dimensions.dart';
import '../base/tones.dart';
import '../base/typo.dart';
import '../keyboard/drawn_keyboard.dart';
import '../keyboard/key_label.dart';
import '../keyboard/keyboard_geometry.dart';
import '../keyboard/falling_note.dart';
import '../keyboard/drawn_key.dart';
import '../drawings/groove_background.dart';
import '../drawings/walking_piano.dart';
import 'ambience.dart';
import 'tok_header.dart';

/// Le cadre de tous les écrans : entête, contenu, piano, étiquettes et clavier.
///
/// Les écrans sont dessinés pour 1440 x 900. Dans une fenêtre plus petite, le contenu et le
/// piano rétrécissent ensemble pour ne jamais se toucher.
class TokScreen extends StatefulWidget {
  const TokScreen({
    super.key,
    required this.title,
    this.header = const TokHeader(),
    this.content,
    this.top = 92,
    this.corner = const [],
    this.lane,
    this.piano,
    this.pianoCentered = false,
    this.labels = const [],
    this.keyboard,
    this.inverse = false,
    this.shortcuts = const {},
    this.freeKeyboard = false,
  });

  /// Le nom de l'écran, pour les lecteurs d'écran.
  final String title;
  final TokHeader header;
  final Widget? content;

  /// Où commence le contenu, sur un écran de 900 px de haut.
  final double top;

  /// Des boutons en haut à gauche.
  final List<Widget> corner;
  final NotesLane? lane;
  final WalkingPiano? piano;
  final bool pianoCentered;
  final List<KeyLabel> labels;

  /// Par défaut, le clavier du joueur au repos.
  final Widget? keyboard;
  final bool inverse;

  /// Des touches du PC, en plus de la tabulation : Échap, les flèches.
  final Map<ShortcutActivator, VoidCallback> shortcuts;

  /// Le clavier répond à l'écran, pas aux étiquettes : on peut y jouer n'importe quelle note.
  final bool freeKeyboard;

  static const template = Size(1440, 900);

  @override
  State<TokScreen> createState() => _TokScreenState();
}

class _TokScreenState extends State<TokScreen> {
  StreamSubscription<int>? _presses;
  Ambience? _ambience;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ambience = Ambience.de(context);
    if (ambience.presses != _ambience?.presses) {
      _presses?.cancel();
      _presses = ambience.presses.listen(_play);
    }
    _ambience = ambience;
  }

  @override
  void dispose() {
    _presses?.cancel();
    super.dispose();
  }

  /// Jouer la touche d'une étiquette la déclenche.
  void _play(int midi) {
    if (widget.freeKeyboard) return;
    final keys = _ambience!.span.place([for (final e in widget.labels) e.pianoKey]);
    final rank = keys.indexOf(midi);
    if (rank >= 0) widget.labels[rank].action?.call();
  }

  @override
  Widget build(BuildContext context) => Inking(
    inverse: widget.inverse,
    child: Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: widget.title,
      child: DefaultTextStyle(
        style: Typo.body(widget.inverse ? Tones.paper : Tones.ink),
        child: CallbackShortcuts(
          bindings: widget.shortcuts,
          child: FocusScope(
            autofocus: true,
            child: LayoutBuilder(builder: (context, c) => _compose(context, c.biggest)),
          ),
        ),
      ),
    ),
  );

  Widget _compose(BuildContext context, Size window) {
    final scale = min(
      1.0,
      min(window.width / TokScreen.template.width, window.height / TokScreen.template.height),
    );
    final top = max(Dimensions.header, widget.top * scale);
    final piano = widget.piano;
    final pianoHeight = (piano?.size ?? 0) * 0.76 * scale;
    final reserve = max(
      widget.labels.isEmpty ? 0.0 : Dimensions.labels + Dimensions.air,
      widget.pianoCentered ? pianoHeight : 0.0,
    );
    // Les boutons du coin tiennent à gauche de la partition.
    final corner =
        (window.width - Dimensions.sheet * min(1, window.width / TokScreen.template.width)) / 2 -
        Dimensions.margin -
        Dimensions.air;
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Tones.paper),
        AnimatedOpacity(
          opacity: widget.inverse ? 1 : 0,
          duration: durationIn(context, Motions.ink),
          curve: Curves.ease,
          child: const GrooveBackground(),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: top,
          bottom: Dimensions.keyboard + reserve,
          child: widget.lane == null
              ? FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.topCenter, child: _content())
              : Column(
                  children: [
                    FittedBox(fit: BoxFit.scaleDown, child: _content()),
                    const SizedBox(height: 4),
                    Expanded(child: widget.lane!),
                  ],
                ),
        ),
        Positioned(top: 0, left: 0, right: 0, child: widget.header),
        Positioned(
          top: 92,
          left: Dimensions.margin,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              for (final button in widget.corner)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: corner),
                  child: FittedBox(fit: BoxFit.scaleDown, child: button),
                ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: Dimensions.keyboard,
          height: Dimensions.labels,
          child: LabelRow(labels: widget.labels, span: Ambience.de(context).span),
        ),
        Positioned(left: 0, right: 0, bottom: 0, child: widget.keyboard ?? const PlayerKeyboard()),
        if (piano != null)
          Positioned(
            right: widget.pianoCentered ? 0 : -14 * scale,
            left: widget.pianoCentered ? 0 : null,
            bottom: Dimensions.keyboard + 1,
            child: IgnorePointer(
              child: Center(
                heightFactor: 1,
                child: SizedBox(
                  height: pianoHeight,
                  child: FittedBox(alignment: Alignment.bottomCenter, child: piano),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _content() => ConstrainedBox(
    constraints: BoxConstraints(minWidth: TokScreen.template.width),
    child: Center(widthFactor: 1, heightFactor: 1, child: widget.content),
  );
}

/// Le clavier du joueur : ses touches enfoncées, et la souris pour en jouer.
class PlayerKeyboard extends StatelessWidget {
  const PlayerKeyboard({
    super.key,
    this.zoom,
    this.states = const {},
    this.names = const {},
    this.pressed = const {},
    this.off = false,
    this.wave = false,
  });

  /// Une partie du clavier. Par défaut, on le voit en entier.
  final KeySpan? zoom;
  final Map<int, PianoKeyState> states;
  final Map<int, String> names;

  /// Des touches que Tok joue lui-même.
  final Set<int> pressed;
  final bool off;
  final bool wave;

  @override
  Widget build(BuildContext context) {
    final ambience = Ambience.de(context);
    return ValueListenableBuilder(
      valueListenable: ambience.pressed,
      builder: (_, player, _) => DrawnKeyboard(
        span: zoom ?? ambience.span,
        states: states,
        names: names,
        pressed: {...pressed, ...player},
        off: off,
        wave: wave,
        onPress: ambience.onPress,
        onRelease: ambience.onRelease,
      ),
    );
  }
}
