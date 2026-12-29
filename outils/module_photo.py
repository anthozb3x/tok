#!/usr/bin/env python3
"""Le module photo : homr, ses modèles et Python, dans un dossier autonome que l'app télécharge.

python outils/module_photo.py preparer              crée atelier/photo/.venv, avec les modèles
python outils/module_photo.py construire <dossier>  fait l'archive, l'essaie et note sa taille

La description va dans app/assets/module_photo.json. L'adresse de l'archive y est vide tant que
personne n'a choisi où l'héberger : voir docs/A_TESTER.md.
"""
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
import venv
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent
PHOTO = RACINE / "atelier/photo"
ENVIRONNEMENT = PHOTO / ".venv"
FICHE = RACINE / "app/assets/module_photo.json"
WINDOWS = sys.platform == "win32"
PYTHON = ENVIRONNEMENT / ("Scripts/python.exe" if WINDOWS else "bin/python")


def preparer():
    pret = ENVIRONNEMENT / "pret"
    if pret.exists():
        return
    venv.create(ENVIRONNEMENT, with_pip=True, clear=True)
    subprocess.run([PYTHON, "-m", "pip", "install", "-q", "-r", PHOTO / "requirements.txt"], check=True)
    subprocess.run([PYTHON, "-c", "from homr.main import download_weights; download_weights(False, False, False)"],
                   check=True, stderr=subprocess.DEVNULL)
    pret.touch()


def construire(vers):
    preparer()
    vers.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(
            [PYTHON, "-m", "PyInstaller", "--noconfirm", "--onedir", "--console", "--log-level", "ERROR", "--name", "lecteur",
             "--collect-all", "homr", "--collect-all", "rapidocr", "--exclude-module", "tkinter", "--distpath", tmp + "/dist",
             "--workpath", tmp + "/build", "--specpath", tmp, PHOTO / "lecteur.py"], check=True)
        module = Path(tmp) / "dist/lecteur"
        licence = next(ENVIRONNEMENT.glob("**/homr-*.dist-info/licenses/LICENSE*"))
        shutil.copyfile(licence, module / "LICENCE homr (AGPL-3.0).txt")
        essayer(module / ("lecteur.exe" if WINDOWS else "lecteur"))
        archive = Path(shutil.make_archive(str(vers / f"module-photo-{'windows' if WINDOWS else 'linux'}"), "zip", module))
    noter(archive)


def essayer(lecteur):
    page = RACINE / "packages/tok_infra/test/photo/images/nette.jpg"
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run([lecteur, "--vers", tmp, page], check=True, env=_sans_python(), stderr=subprocess.DEVNULL)
        if "<step>" not in (Path(tmp) / "1.musicxml").read_text(encoding="utf-8"):
            raise SystemExit("Le module livré ne lit pas la page d'essai.")


def _sans_python():
    # Windows a besoin de SystemRoot et de TEMP. Le Python installé, lui, ne doit pas servir.
    return {k: v for k, v in os.environ.items() if not k.startswith("PYTHON") and k != "PATH"}


def noter(archive):
    fiche = json.loads(FICHE.read_text(encoding="utf-8"))
    fiche |= {"taille": archive.stat().st_size, "sha256": hashlib.sha256(archive.read_bytes()).hexdigest()}
    (archive.parent / "module_photo.json").write_text(json.dumps(fiche, indent=1) + "\n", encoding="utf-8")
    print(f"{archive.name} : {fiche['taille'] / 1e6:.0f} Mo, {fiche['sha256']}")


def main():
    match sys.argv[1:]:
        case ["preparer"]:
            preparer()
        case ["construire", vers]:
            construire(Path(vers))
        case _:
            raise SystemExit(__doc__)


if __name__ == "__main__":
    main()
