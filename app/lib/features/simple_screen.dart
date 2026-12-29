import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:tok_design/tok_design.dart';

/// A screen with a big title, what follows it and labels: the most common shape. Escape does
/// [back], when there is one.
TokScreen simpleScreen({
  required String name,
  required ScreenTitle title,
  required List<KeyLabel> labels,
  TokHeader header = const TokHeader(tab: Tab.repertoire),
  double top = 116,
  double space = 28,
  List<Widget> details = const [],
  WalkingPiano? piano = const WalkingPiano(size: 250),
  bool pianoCentered = false,
  Widget? keyboard,
  VoidCallback? back,
  bool freeKeyboard = false,
}) => TokScreen(
  title: name,
  header: header,
  top: top,
  content: Column(mainAxisSize: MainAxisSize.min, spacing: space, children: [title, ...details]),
  piano: piano,
  pianoCentered: pianoCentered,
  keyboard: keyboard,
  labels: labels,
  freeKeyboard: freeKeyboard,
  shortcuts: {const SingleActivator(LogicalKeyboardKey.escape): ?back},
);
