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


def _report(output, **line):
    print(json.dumps(line), file=output, flush=True)


def _settings():
    from homr.main import ProcessingConfig
    # Sans débogage ni cache, sans carte graphique, et sans chercher de titre : il se trompe trop.
    return ProcessingConfig(False, False, False, False, -1, False, False, False, False)


def read(images, target, report):
    from homr.main import NoStaffDetectedError, process_image
    from homr.music_xml_generator import XmlGeneratorArguments

    for rank, image in enumerate(images, 1):
        report(etape="photo", fait=rank - 1, total=len(images))
        with tempfile.TemporaryDirectory() as tmp:
            # homr écrit à côté de l'image : on lui donne une copie.
            copy = Path(shutil.copy(image, Path(tmp) / f"page{Path(image).suffix.lower()}"))
            with contextlib.suppress(NoStaffDetectedError):
                shutil.copy(process_image(str(copy), _settings(), XmlGeneratorArguments()), target / f"{rank}.musicxml")
    report(etape="photo", fait=len(images), total=len(images))


def main():
    analyzer = argparse.ArgumentParser(prog="lecteur")
    analyzer.add_argument("images", nargs="+")
    analyzer.add_argument("--vers", type=Path, required=True)
    a = analyzer.parse_args()
    a.vers.mkdir(parents=True, exist_ok=True)
    output = sys.stdout
    # homr et ses bibliothèques bavardent : seule notre conversation sort en clair.
    with contextlib.redirect_stdout(sys.stderr):
        read(a.images, a.vers, lambda **line: _report(output, **line))


if __name__ == "__main__":
    main()
