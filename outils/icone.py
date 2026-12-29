#!/usr/bin/env python3
"""Fabrique l'icône de l'app Windows depuis formes.json : le piano sur son papier. Il faut cairosvg et Pillow."""
import io
import json
from pathlib import Path

import cairosvg
from PIL import Image

RACINE = Path(__file__).resolve().parent.parent
piano = json.loads((RACINE / "docs/design/formes.json").read_text(encoding="utf-8"))["poses"]["attend"]
svg = f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="-60 -52 360 360"><rect x="-60" y="-52" width="360" height="360"
rx="76" fill="#EFEBDD"/><path d="{piano}" fill="#111113" fill-rule="evenodd"/></svg>"""
image = Image.open(io.BytesIO(cairosvg.svg2png(bytestring=svg.encode(), output_width=512)))
image.save(RACINE / "app/windows/runner/resources/app_icon.ico", sizes=[(t, t) for t in (16, 24, 32, 48, 64, 128, 256)])
