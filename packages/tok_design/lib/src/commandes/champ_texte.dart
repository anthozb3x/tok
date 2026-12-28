import 'package:flutter/widgets.dart';

import '../base/tons.dart';
import '../base/typo.dart';
import 'actionnable.dart';

/// Un champ d'une ligne, avec son libellé au-dessus.
class ChampTexte extends StatefulWidget {
  const ChampTexte({
    super.key,
    required this.libelle,
    required this.valeur,
    this.onChange,
    this.taille = 24,
  });

  final String libelle;
  final String valeur;
  final ValueChanged<String>? onChange;
  final double taille;

  @override
  State<ChampTexte> createState() => _ChampTexteState();
}

class _ChampTexteState extends State<ChampTexte>
    implements TextSelectionGestureDetectorBuilderDelegate {
  late final _texte = TextEditingController(text: widget.valeur);
  late final _focus = FocusNode()..addListener(() => setState(() {}));
  late final _gestes = TextSelectionGestureDetectorBuilder(delegate: this);

  @override
  final editableTextKey = GlobalKey<EditableTextState>();
  @override
  bool get forcePressEnabled => false;
  @override
  bool get selectionEnabled => true;

  @override
  void didUpdateWidget(ChampTexte ancien) {
    super.didUpdateWidget(ancien);
    if (widget.valeur != ancien.valeur && widget.valeur != _texte.text) _texte.text = widget.valeur;
  }

  @override
  void dispose() {
    _texte.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      ExcludeSemantics(child: Text(widget.libelle, style: Typo.fort(Tons.texteDoux))),
      Semantics(
        label: widget.libelle,
        textField: true,
        child: ContourDeFocus(
          visible: _focus.hasFocus,
          rayon: 14,
          enfant: Container(
            width: 520,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Tons.papierClair,
              borderRadius: BorderRadius.circular(14),
            ),
            child: _gestes.buildGestureDetector(
              behavior: HitTestBehavior.translucent,
              child: EditableText(
                key: editableTextKey,
                controller: _texte,
                focusNode: _focus,
                style: Typo.titre(widget.taille).copyWith(height: 1.2),
                cursorColor: Tons.encre,
                backgroundCursorColor: Tons.papierSombre,
                selectionColor: Tons.papierSombre,
                rendererIgnoresPointer: true,
                onChanged: widget.onChange,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
