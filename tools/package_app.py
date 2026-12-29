#!/usr/bin/env python3
"""Rend l'app construite autonome : l'atelier en exécutable à côté d'elle, et toutes les licences.

python tools/package_app.py <dossier de l'app construite>
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ODE = ROOT / "morceaux/ode-a-la-joie/source.musicxml"
LICENSES = {
    "Tok (AGPL-3.0).txt": "LICENSE",
    "La marque Tok.txt": "MARQUE.md",
    "Sons du piano.txt": "app/assets/sons/CREDITS.md",
    "Verovio (LGPL-3.0).txt": "app/assets/licences/verovio.txt",
    "Python et PyInstaller.txt": "app/assets/licences/python.txt",
    "Bricolage Grotesque (OFL).txt": "packages/tok_design/fonts/licences/OFL-BricolageGrotesque.txt",
    "Onest (OFL).txt": "packages/tok_design/fonts/licences/OFL-Onest.txt",
    "Leipzig (OFL).txt": "packages/tok_design/fonts/licences/OFL-Leipzig.txt",
}


def build_atelier(target):
    """Un dossier, pas un fichier unique : il démarre plus vite et inquiète moins les antivirus."""
    with tempfile.TemporaryDirectory() as job:
        subprocess.run(
            [sys.executable, "-m", "PyInstaller", "--noconfirm", "--clean", "--onedir", "--console", "--log-level", "ERROR",
             "--name", "atelier", "--collect-all", "verovio", "--distpath", job + "/dist", "--workpath", job + "/build",
             "--specpath", job, "run.py"],
            cwd=ROOT / "atelier", check=True)
        shutil.rmtree(target, ignore_errors=True)
        shutil.copytree(Path(job) / "dist/atelier", target, symlinks=True)


def attempt(atelier):
    """Lance l'atelier livré, sans le Python du système, et compare l'Ode à celle de l'app."""
    executable = atelier / ("atelier.exe" if sys.platform == "win32" else "atelier")
    with tempfile.TemporaryDirectory() as tmp:
        folder = Path(tmp) / "ode"
        subprocess.run([executable, "importer", ODE, "--vers", folder], cwd=tmp, env=_without_python(), check=True)
        piece, expected = (json.loads((d / "morceau.json").read_text(encoding="utf-8"))
                            for d in (folder, ROOT / "app/assets/morceaux/ode-a-la-joie"))
        if piece != expected or len(list((folder / "ruban").iterdir())) != 4:
            raise SystemExit("L'atelier livré ne donne pas le même morceau.")


def _without_python():
    return {k: v for k, v in os.environ.items() if not k.startswith("PYTHON") and k != "PATH"}


def copy_licenses(target):
    target.mkdir(exist_ok=True)
    for name, source in LICENSES.items():
        shutil.copyfile(ROOT / source, target / name)


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    app = Path(sys.argv[1])
    build_atelier(app / "atelier")
    attempt(app / "atelier")
    copy_licenses(app / "licences")
    size = sum(f.stat().st_size for f in app.rglob("*") if f.is_file())
    print(f"App complète : {size / 1e6:.0f} Mo")


if __name__ == "__main__":
    main()
