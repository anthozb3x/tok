import json
import re
import subprocess
import sys
from pathlib import Path

import cairosvg
import pytest
import verovio
from test_atelier import NOTE_ID, ODE, content, launch, read_json

ROOT = Path(__file__).resolve().parents[2]
PAGE = ('<score-partwise><part><measure><attributes><divisions>{d}</divisions><key><fifths>1</fifths></key><time><beats>4'
        "</beats><beat-type>4</beat-type></time><clef><sign>G</sign><line>2</line></clef></attributes>{m}</measure></part>"
        "</score-partwise>")
NOTE = ("<note><pitch><step>{}</step><alter>{}</alter><octave>4</octave></pitch><duration>{}</duration><voice>1</voice>"
        "</note>")

# Un faux module : il écrit les pages qu'on lui a préparées à côté des images.
FAKE = """
import json, pathlib, shutil, sys
vers, images = pathlib.Path(sys.argv[2]), sys.argv[3:]
for rang, image in enumerate(images, 1):
    print(json.dumps({"etape": "photo", "fait": rang, "total": len(images)}), flush=True)
    page = pathlib.Path(image).with_suffix(".musicxml")
    if page.exists():
        shutil.copy(page, vers / f"{rang}.musicxml")
"""


@pytest.fixture
def read(tmp_path, capsys):
    fake = tmp_path / "faux.py"
    fake.write_text(FAKE)

    def read(*pages, reader=(sys.executable, str(fake))):
        images = []
        for rank, page in enumerate(pages, 1):
            image = tmp_path / f"photo{rank}.jpg"
            image.write_bytes(b"image %d" % rank)
            if page:
                image.with_suffix(".musicxml").write_text(page)
            images.append(image)
        return launch(capsys, "lire-photo", *images, "--vers", tmp_path / "lu", "--lecteur", json.dumps(reader))

    return read


def test_pho_05_photos_give_a_normal_piece_with_its_doubts(read, tmp_path):
    correct = PAGE.format(d=1, m=NOTE.format("G", 0, 4))
    weird = PAGE.format(d=1, m=NOTE.format("A", -1, 3))
    code, lines = read(correct, weird, correct)
    assert code == 0
    assert {"etape": "photo", "fait": 2, "total": 3} in lines
    read = tmp_path / "lu"
    assert (read / "photos/02.jpg").read_bytes() == b"image 2"
    assert {"source.musicxml", "morceau.json", "ruban/01.svg", "passages/01.svg"} <= content(read).keys()
    checkup = read_json(read / "controle.json")
    assert checkup["pages"] == [1, 2, 3]
    assert sorted((d["genre"], d["mesure"]) for d in checkup["doutes"]) == [("alteration", 2), ("rythme", 2)]


def test_pho_06_pages_follow_each_other_in_a_single_piece(read, tmp_path):
    # La deuxième page compte plus finement : ses durées restent justes.
    code, _ = read(PAGE.format(d=1, m=NOTE.format("G", 0, 4)), None, PAGE.format(d=4, m=NOTE.format("A", 0, 8) * 2))
    assert code == 0
    piece = read_json(tmp_path / "lu/morceau.json")
    assert [(m["numero"], m["debut"]) for m in piece["mesures"]] == [(1, 0), (2, 4)]
    assert [(n["mesure"], n["debut"], n["duree"]) for n in piece["notes"]] == [(1, 0, 4), (2, 4, 2), (2, 6, 2)]
    source = (tmp_path / "lu/source.musicxml").read_text(encoding="utf-8")
    assert re.findall(r'<measure number="(\d+)"', source) == ["1", "2"]
    # La clé et l'armure ne sont pas réécrites à chaque page.
    assert source.count("<clef>") == source.count("<key>") == 1
    # La page sans portée ne compte pas de mesure.
    assert read_json(tmp_path / "lu/controle.json")["pages"] == [1, 2, 2]


def test_pho_08_an_unreadable_photo_adds_nothing(read, tmp_path):
    for page in (None, "<score-partwise><part><measure/></part></score-partwise>"):
        code, lines = read(page)
        assert (code, lines[-1]["erreur"]) == (1, "photoIllisible")
    code, lines = read(None, reader=["/absent"])
    assert lines[-1]["erreur"] == "modulePhotoAbsent"
    code, lines = read(None, reader=[sys.executable, "-c", "raise SystemExit('panne')"])
    assert (lines[-1]["erreur"], lines[-1]["detail"].strip()) == ("photoIllisible", "panne")
    assert not (tmp_path / "lu").exists()


def test_pho_09_a_clean_picture_of_the_ode_gives_its_pitches_back(tmp_path, capsys):
    """Avec le vrai module : deux pages dessinées par Verovio, puis relues."""
    subprocess.run([sys.executable, ROOT / "tools/photo_module.py", "preparer"], check=True)
    environment = ROOT / "atelier/photo/.venv"
    python = environment / ("Scripts/python.exe" if sys.platform == "win32" else "bin/python")
    images = []
    for rank, measures in enumerate(("1-8", "9-16"), 1):
        tool = verovio.toolkit()
        tool.setOptions({"breaks": "auto", "pageWidth": 1400, "adjustPageHeight": True, "header": "none", "footer": "none"})
        tool.select({"measureRange": measures})
        tool.loadData(ODE.read_text(encoding="utf-8"))
        images.append(tmp_path / f"page{rank}.png")
        cairosvg.svg2png(bytestring=tool.renderToSVG(1).encode(), write_to=str(images[-1]), output_width=1800,
                         background_color="white")
    code, lines = launch(capsys, "lire-photo", *images, "--vers", tmp_path / "lu", "--lecteur",
                          json.dumps([str(python), str(ROOT / "atelier/photo/reader.py")]))
    assert code == 0, lines
    read, expected = (read_json(d / "morceau.json") for d in (tmp_path / "lu", ROOT / "app/assets/morceaux/ode-a-la-joie"))
    assert len(read["mesures"]) == 16

    def pitches(piece):
        return [(n["mesure"], n["main"], n["debut"], n["midi"]) for n in piece["notes"]]

    correct = len(set(pitches(read)) & set(pitches(expected)))
    assert correct / 81 >= 0.95, f"{correct} hauteurs sur 81"
    drawn = {i for f in (tmp_path / "lu/ruban").iterdir() for i in NOTE_ID.findall(f.read_text(encoding="utf-8"))}
    assert drawn == {n["id"] for n in read["notes"]}
