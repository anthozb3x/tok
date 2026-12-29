"""The photo module: reads score pages with homr. It lives in its own environment.

lecteur --vers <folder> page1.jpg page2.png

Writes `1.musicxml`, `2.musicxml`… in the folder and tells where it stands, one JSON line per page.
A page without a staff gives no file.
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
    # Without debug or cache, without a graphics card, and without looking for a title: it is wrong too often.
    return ProcessingConfig(False, False, False, False, -1, False, False, False, False)


def read(images, target, report):
    from homr.main import NoStaffDetectedError, process_image
    from homr.music_xml_generator import XmlGeneratorArguments

    for rank, image in enumerate(images, 1):
        report(etape="photo", fait=rank - 1, total=len(images))
        with tempfile.TemporaryDirectory() as tmp:
            # homr writes next to the image: we give it a copy.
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
    # homr and its libraries are chatty: only our own conversation comes out clear.
    with contextlib.redirect_stdout(sys.stderr):
        read(a.images, a.vers, lambda **line: _report(output, **line))


if __name__ == "__main__":
    main()
