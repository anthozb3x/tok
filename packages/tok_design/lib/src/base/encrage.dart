import 'package:flutter/widgets.dart';

import 'tons.dart';

/// Le fond et le trait de l'écran : la prise gravée les inverse.
class Encrage extends InheritedWidget {
  const Encrage({super.key, required this.inverse, required super.child});

  final bool inverse;

  static bool estInverse(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Encrage>()?.inverse ?? false;

  static Color fond(BuildContext context) => estInverse(context) ? Tons.encre : Tons.papier;
  static Color trait(BuildContext context) => estInverse(context) ? Tons.papier : Tons.encre;

  @override
  bool updateShouldNotify(Encrage ancien) => ancien.inverse != inverse;
}

/// La durée d'un mouvement, nulle avec « moins d'animations ».
Duration dureeSelon(BuildContext context, Duration duree) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false ? Duration.zero : duree;
