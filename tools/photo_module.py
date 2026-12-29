#!/usr/bin/env python3
"""The photo module: homr, its models and Python, in a self-contained folder the app downloads.

python tools/photo_module.py prepare          creates atelier/photo/.venv, with the models
python tools/photo_module.py build <folder>   makes the archive, tries it and notes its size

The description goes in app/assets/module_photo.json. The archive's address is empty there until
someone chooses where to host it: see docs/A_TESTER.md.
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

ROOT = Path(__file__).resolve().parent.parent
PHOTO = ROOT / "atelier/photo"
ENVIRONMENT = PHOTO / ".venv"
CARD = ROOT / "app/assets/module_photo.json"
WINDOWS = sys.platform == "win32"
PYTHON = ENVIRONMENT / ("Scripts/python.exe" if WINDOWS else "bin/python")


def prepare():
    ready = ENVIRONMENT / "pret"
    if ready.exists():
        return
    venv.create(ENVIRONMENT, with_pip=True, clear=True)
    subprocess.run([PYTHON, "-m", "pip", "install", "-q", "-r", PHOTO / "requirements.txt"], check=True)
    subprocess.run([PYTHON, "-c", "from homr.main import download_weights; download_weights(False, False, False)"],
                   check=True, stderr=subprocess.DEVNULL)
    ready.touch()


def build(target):
    prepare()
    target.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run(
            [PYTHON, "-m", "PyInstaller", "--noconfirm", "--onedir", "--console", "--log-level", "ERROR", "--name", "lecteur",
             "--collect-all", "homr", "--collect-all", "rapidocr", "--exclude-module", "tkinter", "--distpath", tmp + "/dist",
             "--workpath", tmp + "/build", "--specpath", tmp, PHOTO / "reader.py"], check=True)
        module = Path(tmp) / "dist/lecteur"
        license = next(ENVIRONMENT.glob("**/homr-*.dist-info/licenses/LICENSE*"))
        shutil.copyfile(license, module / "LICENCE homr (AGPL-3.0).txt")
        attempt(module / ("lecteur.exe" if WINDOWS else "lecteur"))
        archive = Path(shutil.make_archive(str(target / f"module-photo-{'windows' if WINDOWS else 'linux'}"), "zip", module))
    note(archive)


def attempt(reader):
    page = ROOT / "packages/tok_infra/test/photo/images/nette.jpg"
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run([reader, "--vers", tmp, page], check=True, env=_without_python(), stderr=subprocess.DEVNULL)
        if "<step>" not in (Path(tmp) / "1.musicxml").read_text(encoding="utf-8"):
            raise SystemExit("Le module livré ne lit pas la page d'essai.")


def _without_python():
    # Windows needs SystemRoot and TEMP. The installed Python must not be used.
    return {k: v for k, v in os.environ.items() if not k.startswith("PYTHON") and k != "PATH"}


def note(archive):
    card = json.loads(CARD.read_text(encoding="utf-8"))
    card |= {"taille": archive.stat().st_size, "sha256": hashlib.sha256(archive.read_bytes()).hexdigest()}
    (archive.parent / "module_photo.json").write_text(json.dumps(card, indent=1) + "\n", encoding="utf-8")
    print(f"{archive.name} : {card['taille'] / 1e6:.0f} Mo, {card['sha256']}")


def main():
    match sys.argv[1:]:
        case ["prepare"]:
            prepare()
        case ["build", target]:
            build(Path(target))
        case _:
            raise SystemExit(__doc__)


if __name__ == "__main__":
    main()
