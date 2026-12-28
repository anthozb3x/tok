#!/usr/bin/env python3
"""Recopie docs/design/formes.json dans un script, pour ouvrir les maquettes sans serveur."""
from pathlib import Path

DESIGN = Path(__file__).resolve().parent.parent / "docs/design"
formes = (DESIGN / "formes.json").read_text(encoding="utf-8").strip()
(DESIGN / "html/formes.js").write_text(
    f"// Généré par outils/formes.py depuis formes.json. Ne pas modifier.\nconst FORMES = {formes};\n", encoding="utf-8")
