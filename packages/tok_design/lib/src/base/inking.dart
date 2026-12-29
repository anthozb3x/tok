import 'package:flutter/widgets.dart';

import 'tones.dart';

/// The background and the stroke of the screen: an engraved take inverts them.
class Inking extends InheritedWidget {
  const Inking({super.key, required this.inverse, required super.child});

  final bool inverse;

  static bool isInverted(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Inking>()?.inverse ?? false;

  static Color background(BuildContext context) => isInverted(context) ? Tones.ink : Tones.paper;
  static Color stroke(BuildContext context) => isInverted(context) ? Tones.paper : Tones.ink;

  @override
  bool updateShouldNotify(Inking old) => old.inverse != inverse;
}

/// The duration of a motion, zero with "reduced motion".
Duration durationIn(BuildContext context, Duration duration) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false ? Duration.zero : duration;
