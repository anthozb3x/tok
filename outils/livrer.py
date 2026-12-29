#!/usr/bin/env python3
"""Rend l'app construite autonome : l'atelier en exécutable à côté d'elle, et toutes les licences.

python outils/livrer.py <dossier de l'app construite>
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent
ODE = RACINE / "morceaux/ode-a-la-joie/source.musicxml"
LICENCES = {
    "Tok (AGPL-3.0).txt": "LICENSE",
    "La marque Tok.txt": "MARQUE.md",
    "Sons du piano.txt": "app/assets/sons/CREDITS.md",
    "Verovio (LGPL-3.0).txt": "app/assets/licences/verovio.txt",
    "Python et PyInstaller.txt": "app/assets/licences/python.txt",
    "Bricolage Grotesque (OFL).txt": "packages/tok_design/fonts/licences/OFL-BricolageGrotesque.txt",
    "Onest (OFL).txt": "packages/tok_design/fonts/licences/OFL-Onest.txt",
    "Leipzig (OFL).txt": "packages/tok_design/fonts/licences/OFL-Leipzig.txt",
}


def construire_atelier(vers):
    """Un dossier, pas un fichier unique : il démarre plus vite et inquiète moins les antivirus."""
    with tempfile.TemporaryDirectory() as travail:
        subprocess.run(
            [sys.executable, "-m", "PyInstaller", "--noconfirm", "--clean", "--onedir", "--console", "--log-level", "ERROR",
             "--name", "atelier", "--collect-all", "verovio", "--distpath", travail + "/dist", "--workpath", travail + "/build",
             "--specpath", travail, "lancer.py"],
            cwd=RACINE / "atelier", check=True)
        shutil.rmtree(vers, ignore_errors=True)
        shutil.copytree(Path(travail) / "dist/atelier", vers, symlinks=True)


def essayer(atelier):
    """Lance l'atelier livré, sans le Python du système, et compare l'Ode à celle de l'app."""
    executable = atelier / ("atelier.exe" if sys.platform == "win32" else "atelier")
    with tempfile.TemporaryDirectory() as tmp:
        dossier = Path(tmp) / "ode"
        subprocess.run([executable, "importer", ODE, "--vers", dossier], cwd=tmp, env=_sans_python(), check=True)
        morceau, attendu = (json.loads((d / "morceau.json").read_text(encoding="utf-8"))
                            for d in (dossier, RACINE / "app/assets/morceaux/ode-a-la-joie"))
        if morceau != attendu or len(list((dossier / "ruban").iterdir())) != 4:
            raise SystemExit("L'atelier livré ne donne pas le même morceau.")


def _sans_python():
    return {k: v for k, v in os.environ.items() if not k.startswith("PYTHON") and k != "PATH"}


def copier_licences(vers):
    vers.mkdir(exist_ok=True)
    for nom, source in LICENCES.items():
        shutil.copyfile(RACINE / source, vers / nom)


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    app = Path(sys.argv[1])
    construire_atelier(app / "atelier")
    essayer(app / "atelier")
    copier_licences(app / "licences")
    taille = sum(f.stat().st_size for f in app.rglob("*") if f.is_file())
    print(f"App complète : {taille / 1e6:.0f} Mo")


if __name__ == "__main__":
    main()
