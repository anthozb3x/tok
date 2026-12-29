#!/usr/bin/env python3
"""Recopie docs/design/formes.json dans un script pour les maquettes et dans un fichier Dart pour tok_design."""
import json
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent
DESIGN = RACINE / "docs/design"
AVERTISSEMENT = "// Généré par outils/formes.py depuis formes.json. Ne pas modifier.\n"
TONS = {"#111113": "Tons.encre", "#EFEBDD": "Tons.papier", "#FBF9F2": "Tons.papierClair", "#CFC9B7": "Tons.papierSombre"}

texte = (DESIGN / "formes.json").read_text(encoding="utf-8").strip()
formes = json.loads(texte)
(DESIGN / "html/formes.js").write_text(f"{AVERTISSEMENT}const FORMES = {texte};\n", encoding="utf-8")

poses = "\n".join(f"  '{nom}': '{chemin}'," for nom, chemin in formes["poses"].items())
pochettes = "\n".join(
    f"  '{nom}': (\n    fond: {TONS[p['fond']]},\n    trait: {TONS[p['trait']]},\n    chemin: '{p['chemin']}',\n  ),"
    for nom, p in formes["pochettes"].items())
largeur, hauteur = formes["mot"]["boite"][2:]
(RACINE / "packages/tok_design/lib/src/base/formes.g.dart").write_text(f"""{AVERTISSEMENT}import 'package:flutter/painting.dart';

import 'tons.dart';

const cheminsPoses = {{
{poses}
}};

const cheminsPochettes = <String, ({{Color fond, Color trait, String chemin}})>{{
{pochettes}
}};

const boiteMot = Size({largeur}, {hauteur});
const cheminMot = '{formes['mot']['chemin']}';

const cheminCle = '{formes['cle']}';
""", encoding="utf-8")
