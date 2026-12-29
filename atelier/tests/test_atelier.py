import json
import re
import subprocess
import sys
import time
import zipfile
from pathlib import Path

import jsonschema
import pytest

from atelier import midi, musicxml
from atelier.command import main
from atelier.sheet import describe

ROOT = Path(__file__).resolve().parents[2]
ODE = ROOT / "morceaux/ode-a-la-joie/source.musicxml"
BOOK = ROOT / "app/assets/morceaux/ode-a-la-joie"
SCHEMA = json.loads((ROOT / "atelier/atelier/morceau.schema.json").read_text(encoding="utf-8"))
NOTE_ID = re.compile(r'<g id="([^"]+)" class="(?:note|note [^"]*)"')


def launch(capsys, *arguments):
    code = main([str(a) for a in arguments])
    return code, [json.loads(line) for line in capsys.readouterr().out.splitlines()]


def content(folder):
    return {str(f.relative_to(folder)): f.read_bytes() for f in sorted(folder.rglob("*")) if f.is_file()}


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def midi_file(track):
    octets = bytes([*track, 0, 0xFF, 0x2F, 0])
    return b"MThd\0\0\0\6\0\1\0\1\0\x60MTrk" + len(octets).to_bytes(4, "big") + octets


@pytest.fixture
def ode(tmp_path, capsys):
    folder = tmp_path / "ode"
    assert launch(capsys, "importer", ODE, "--vers", folder)[0] == 0
    return folder


def test_ate_01_import_creates_the_expected_folder(ode, tmp_path, capsys):
    expected = {"source.musicxml", "morceau.json", "controle.json"} | {
        f"{kind}/0{i}.svg" for kind in ("ruban", "passages") for i in range(1, 5)}
    assert {c.replace("\\", "/") for c in content(ode)} == expected

    mxl = tmp_path / "ode.mxl"
    with zipfile.ZipFile(mxl, "w") as archive:
        archive.writestr("META-INF/container.xml",
                         '<container><rootfiles><rootfile full-path="a.xml"/></rootfiles></container>')
        archive.writestr("a.xml", ODE.read_bytes())
    assert launch(capsys, "importer", mxl, "--vers", tmp_path / "mxl")[0] == 0
    assert content(tmp_path / "mxl") == content(ode)


def test_ate_02_every_note_has_a_unique_id_and_old_ones_stay():
    root = musicxml.open_score(
        b'<score-partwise><part><measure><note id="a"/><note/><note id="t1-1-2"/><note id="a"/></measure>'
        b"<measure><note/></measure></part></score-partwise>", ".musicxml")
    musicxml.identifier(root)
    ids = [n.get("id") for n in root.iter("note")]
    assert ids == ["a", "t1-1-2x", "t1-1-2", "t1-1-4", "t1-2-1"]
    musicxml.identifier(root)
    assert [n.get("id") for n in root.iter("note")] == ids


def test_ate_03_every_passage_is_drawn_as_a_ribbon_and_as_a_page(ode):
    for i in range(1, 5):
        ribbon, page = ((ode / kind / f"0{i}.svg").read_text(encoding="utf-8") for kind in ("ruban", "passages"))
        assert len(re.findall('class="system"', ribbon)) == 1
        assert len(re.findall('class="system"', page)) == 2
        assert set(NOTE_ID.findall(ribbon)) == set(NOTE_ID.findall(page))


def test_ate_04_the_81_ids_are_in_the_drawings_and_no_other(ode):
    known = {n["id"] for n in read_json(ode / "morceau.json")["notes"]}
    assert len(known) == 81
    for kind in ("ruban", "passages"):
        drawn = [i for f in (ode / kind).iterdir() for i in NOTE_ID.findall(f.read_text(encoding="utf-8"))]
        assert sorted(drawn) == sorted(known)


def test_ate_05_piece_json_follows_the_schema(ode):
    piece = read_json(ode / "morceau.json")
    jsonschema.validate(piece, SCHEMA)
    assert piece["version"] == 1
    with pytest.raises(jsonschema.ValidationError):
        jsonschema.validate(piece | {"notes": [piece["notes"][0] | {"midi": 200}]}, SCHEMA)


def test_ate_06_progress_and_errors_come_out_as_json(tmp_path, capsys):
    code, lines = launch(capsys, "importer", ODE, "--vers", tmp_path / "ode")
    assert code == 0
    assert {"etape": "dessin", "fait": 3, "total": 8} in lines
    assert lines[-1] == {"etape": "fini", "fait": 1, "total": 1}
    fake = tmp_path / "faux.musicxml"
    for text, mistake in (("<html/>", "illisible"), ("bonjour", "illisible"), ("", "vide"),
                          ("<score-partwise><part><measure/></part></score-partwise>", "sansNote")):
        fake.write_text(text)
        code, lines = launch(capsys, "importer", fake, "--vers", tmp_path / "faux")
        assert (code, lines[-1]["erreur"]) == (1, mistake)
        assert lines[-1]["message"].endswith(".")
    code, lines = launch(capsys, "importer", tmp_path / "a.pdf", "--vers", tmp_path / "faux")
    assert lines[-1]["erreur"] == "formatInconnu"


def test_ate_07_a_failure_leaves_and_touches_nothing(ode, tmp_path, capsys, monkeypatch):
    before = content(ode)
    code, lines = launch(capsys, "importer", ODE, "--vers", ode)
    assert (code, lines[-1]["erreur"]) == (1, "existeDeja")

    # A breakdown in the middle of writing, during a replacement.
    def breakdown(folder, files):
        (folder / "morceau.json").write_text("{")
        raise OSError("disque plein")

    monkeypatch.setattr("atelier.pieces.write", breakdown)
    for gesture in (["importer", ODE, "--vers", ode, "--remplacer"], ["importer", ODE, "--vers", tmp_path / "neuf"],
                  ["redessiner", ode]):
        with pytest.raises(OSError):
            launch(capsys, *gesture)
    assert content(ode) == before
    assert [d.name for d in tmp_path.iterdir()] == ["ode"]


def test_ate_08_redrawing_keeps_the_ids(ode, capsys):
    before = content(ode)
    (ode / "ruban/01.svg").write_text("abîmé")
    (ode / "passages/04.svg").unlink()
    assert launch(capsys, "redessiner", ode)[0] == 0
    assert content(ode) == before


def test_ate_09_a_midi_file_gives_a_folder_without_drawings(tmp_path, capsys):
    source = tmp_path / "valse.mid"
    source.write_bytes(midi_file([0, 0x90, 60, 80, 96, 60, 0, 0, 48, 80, 96, 48, 0]))
    assert launch(capsys, "importer", source, "--vers", tmp_path / "valse")[0] == 0
    piece = read_json(tmp_path / "valse/morceau.json")
    jsonschema.validate(piece, SCHEMA)
    assert (piece["titre"], piece["dessins"], piece["tempo"]) == ("valse", False, 120)
    assert [(n["midi"], n["main"], n["debut"]) for n in piece["notes"]] == [(60, "droite", 0), (48, "gauche", 1)]
    assert sorted(content(tmp_path / "valse")) == ["controle.json", "morceau.json", "source.mid"]


def test_ate_10_importing_the_ode_takes_less_than_five_seconds(tmp_path):
    start = time.monotonic()
    subprocess.run([sys.executable, "-m", "atelier", "importer", ODE, "--vers", tmp_path / "ode"],
                   check=True, cwd=ROOT / "atelier", stdout=subprocess.DEVNULL)
    assert time.monotonic() - start < 5


def test_ate_04_the_ode_bundled_with_the_app_is_up_to_date(ode):
    assert content(BOOK) == content(ode)


def test_ate_05_ties_grace_notes_and_pedal():
    def note(steps, duration, plus=""):
        return f"<note>{plus}<pitch><step>{steps}</step><octave>4</octave></pitch><duration>{duration}</duration></note>"

    pedal = '<direction><direction-type><pedal type="{}"/></direction-type></direction>'
    root = musicxml.open_score(
        ("<score-partwise><part><measure>" + pedal.format("start") + note("C", 4, '<tie type="start"/>')
         + "</measure><measure>" + note("C", 1, '<tie type="stop"/>') + "<note><grace/><pitch><step>D</step>"
         "<octave>4</octave></pitch></note>" + note("E", 3) + pedal.format("stop")
         + "</measure></part></score-partwise>").encode(), ".musicxml")
    musicxml.identifier(root)
    do, grace, mi = describe(musicxml.read(root, "essai"), True)["notes"]
    assert (do["duree"], do["liees"], do["resonance"]) == (5, ["t1-2-1"], 8)
    assert (grace["petite"], grace["debut"]) == (True, 4.875)
    assert (mi["debut"], mi["duree"]) == (5, 3)


def test_ate_06_a_truncated_midi_never_crashes_the_reader():
    from atelier.failures import Failure
    whole = midi_file([0, 0x90, 60, 80, 96, 60, 0])
    for i in range(1, len(whole)):
        try:
            midi.read(whole[:i], "x")
        except Failure as e:
            assert e.code == "illisible"
