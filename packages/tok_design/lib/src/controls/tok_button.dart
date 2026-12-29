import 'package:flutter/widgets.dart';

import '../base/inking.dart';
import '../base/dimensions.dart';
import '../base/tones.dart';
import '../base/typo.dart';
import 'actionable.dart';

enum TokButtonStyle { full, light, simple }

/// Un bouton en pilule. Avec [icone] seule, il est rond.
class TokButton extends StatelessWidget {
  const TokButton(
    this.text, {
    super.key,
    this.style = TokButtonStyle.simple,
    this.action,
    this.before,
    this.after,
  }) : icon = null;

  /// [texte] est lu par les lecteurs d'écran.
  const TokButton.round(
    this.text, {
    super.key,
    required Widget this.icon,
    this.style = TokButtonStyle.simple,
    this.action,
  }) : before = null,
       after = null;

  final String text;
  final TokButtonStyle style;
  final VoidCallback? action;
  final Widget? icon;
  final Widget? before;
  final Widget? after;

  @override
  Widget build(BuildContext context) {
    final (background, stroke) = switch (style) {
      TokButtonStyle.full => (Inking.stroke(context), Inking.background(context)),
      TokButtonStyle.light => (Tones.lightPaper, Tones.ink),
      TokButtonStyle.simple => (null, Inking.stroke(context)),
    };
    final round = icon != null;
    return Semantics(
      button: true,
      enabled: action != null,
      label: text,
      excludeSemantics: true,
      onTap: action,
      child: Actionable(
        action: action,
        child: Container(
          constraints: BoxConstraints(
            minHeight: Dimensions.button,
            minWidth: Dimensions.button,
            maxWidth: round ? Dimensions.button : double.infinity,
          ),
          padding: EdgeInsets.symmetric(horizontal: round ? 0 : 20),
          decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(23)),
          child: IconTheme(
            data: IconThemeData(color: stroke),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (before != null) ...[before!, const SizedBox(width: 10)],
                if (round)
                  icon!
                else
                  Text(text, style: Typo.action(stroke), maxLines: 1, softWrap: false),
                if (after != null) ...[const SizedBox(width: 10), after!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
