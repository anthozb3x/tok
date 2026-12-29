"""Le module photo : lit des pages de partition avec homr. Il vit dans son propre environnement.

lecteur --vers <dossier> page1.jpg page2.png

Écrit `1.musicxml`, `2.musicxml`… dans le dossier et dit où il en est, une ligne de JSON par page.
Une page sans portée ne donne pas de fichier.
"""
import argparse
import contextlib
import json
import shutil
import sys
import tempfile
from pathlib import Path


def _dire(sortie, **ligne):
    print(json.dumps(ligne), file=sortie, flush=True)


def _reglages():
    from homr.main import ProcessingConfig
    # Sans débogage ni cache, sans carte graphique, et sans chercher de titre : il se trompe trop.
    return ProcessingConfig(False, False, False, False, -1, False, False, False, False)


def lire(images, vers, dire):
    from homr.main import NoStaffDetectedError, process_image
    from homr.music_xml_generator import XmlGeneratorArguments

    for rang, image in enumerate(images, 1):
        dire(etape="photo", fait=rang - 1, total=len(images))
        with tempfile.TemporaryDirectory() as tmp:
            # homr écrit à côté de l'image : on lui donne une copie.
            copie = Path(shutil.copy(image, Path(tmp) / f"page{Path(image).suffix.lower()}"))
            with contextlib.suppress(NoStaffDetectedError):
                shutil.copy(process_image(str(copie), _reglages(), XmlGeneratorArguments()), vers / f"{rang}.musicxml")
    dire(etape="photo", fait=len(images), total=len(images))


def principal():
    analyseur = argparse.ArgumentParser(prog="lecteur")
    analyseur.add_argument("images", nargs="+")
    analyseur.add_argument("--vers", type=Path, required=True)
    a = analyseur.parse_args()
    a.vers.mkdir(parents=True, exist_ok=True)
    sortie = sys.stdout
    # homr et ses bibliothèques bavardent : seule notre conversation sort en clair.
    with contextlib.redirect_stdout(sys.stderr):
        lire(a.images, a.vers, lambda **ligne: _dire(sortie, **ligne))


if __name__ == "__main__":
    principal()
