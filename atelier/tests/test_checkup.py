import json

import jsonschema
import pytest
from test_atelier import NOTE_ID, ODE, SCHEMA, content, launch, read_json

from atelier import musicxml
from atelier.checkup import review

ATTRIBUTES = ("<attributes><divisions>2</divisions><key><fifths>{}</fifths></key>"
             "<time><beats>4</beats><beat-type>4</beat-type></time></attributes>")


def note(steps="C", duration=8, voice=1, altered=0, plus=""):
    return (f"<note>{plus}<pitch><step>{steps}</step><alter>{altered}</alter><octave>4</octave></pitch>"
            f"<duration>{duration}</duration><voice>{voice}</voice></note>")


def sheet(*measures, fifths=0):
    body = "".join(f"<measure>{ATTRIBUTES.format(fifths) if i == 0 else ''}{m}</measure>" for i, m in enumerate(measures))
    root = musicxml.open_score(f"<score-partwise><part>{body}</part></score-partwise>".encode(), ".xml")
    musicxml.identifier(root)
    return root


def doubts(*measures, photo=False, fifths=0):
    return review(sheet(*measures, fifths=fifths), photo)


@pytest.fixture
def fake(tmp_path, capsys):
    """L'Ode avec une noire lue comme une croche, mesure 6."""
    source = tmp_path / "fausse.musicxml"
    text = ODE.read_text(encoding="utf-8")
    before = '<note id="n27"><pitch><step>E</step><octave>4</octave></pitch><duration>2</duration>'
    assert before in text
    source.write_text(text.replace(before, before.replace(">2<", ">1<")), encoding="utf-8")
    assert launch(capsys, "importer", source, "--vers", tmp_path / "ode")[0] == 0
    return tmp_path / "ode"


def correct(capsys, folder, measure, *gestures):
    code, lines = launch(capsys, "corriger", folder, "--mesure", measure, "--gestes", json.dumps(gestures))
    assert code == 0, lines


def notes(folder, measure):
    return [n for n in read_json(folder / "morceau.json")["notes"] if n["mesure"] == measure]


def test_ctl_01_a_voice_too_short_or_too_long_raises_a_rhythm_doubt():
    full, two_voices = note(), note(voice=1) + "<backup><duration>8</duration></backup>"
    assert doubts(full, note(duration=7), full) == [
        {"genre": "rythme", "mesure": 2, "main": "droite", "statut": "a_verifier", "trouve": 3.5, "attendu": 4}]
    assert [d["trouve"] for d in doubts(full, note(duration=9), full)] == [4.5]
    # Une deuxième voix peut s'arrêter avant la fin, mais pas déborder.
    assert doubts(full, two_voices + note(duration=4, voice=2), full) == []
    assert [d["trouve"] for d in doubts(full, two_voices + note(duration=10, voice=2), full)] == [5]
    # Les petites notes et les accords ne comptent pas en plus.
    assert doubts(full, "<note><grace/><pitch><step>C</step><octave>4</octave></pitch></note>" + full
                  + note("E", plus="<chord/>"), full) == []


def test_ctl_02_a_pickup_and_its_ending_raise_no_doubt():
    full = note()
    assert doubts(note(duration=2), full, note(duration=6)) == []
    assert doubts(note(duration=2), full, full) == []
    # Une fin trop courte sans levée reste un doute, comme une levée qui ne s'accorde pas.
    assert [d["mesure"] for d in doubts(full, full, note(duration=6))] == [3]
    assert [d["mesure"] for d in doubts(note(duration=2), full, note(duration=5))] == [1, 3]


def test_ctl_03_a_lone_accidental_raises_a_doubt_for_a_photo():
    full, sharp = note(), note("G", altered=1)
    assert doubts(full, sharp, full) == []
    single = doubts(full, sharp, full, photo=True)
    assert [(d["genre"], d["mesure"], d["note"]) for d in single] == [("alteration", 2, "t1-2-1")]
    # Deux fois la même, c'est voulu. Dans la tonalité aussi.
    assert doubts(full, sharp, sharp, photo=True) == []
    assert doubts(note("G"), note("F", altered=1), note("G"), photo=True, fifths=1) == []
    assert len(doubts(note("G"), note("F"), note("G"), photo=True, fifths=1)) == 1


def test_ctl_08_a_correction_keeps_the_other_ids_and_redraws(fake, capsys):
    before = {n["id"]: n for n in read_json(fake / "morceau.json")["notes"]}
    correct(capsys, fake, 6, {"geste": "changer", "id": "n27", "duree": 1})
    piece = read_json(fake / "morceau.json")
    jsonschema.validate(piece, SCHEMA)
    after = {n["id"]: n for n in piece["notes"]}
    assert after.keys() == before.keys()
    assert (after["n27"]["duree"], after["n28"]["debut"], after["n30"]["debut"]) == (1, 23, 24)
    assert read_json(fake / "controle.json")["doutes"][0]["statut"] == "corrigee"
    for kind in ("ruban", "passages"):
        drawn = [i for f in (fake / kind).iterdir() for i in NOTE_ID.findall(f.read_text(encoding="utf-8"))]
        assert sorted(drawn) == sorted(after)


def test_ctl_07_change_put_a_rest_add_and_delete(fake, capsys):
    correct(capsys, fake, 6, {"geste": "changer", "id": "n25", "midi": 66},
             {"geste": "silence", "id": "n26"},
             {"geste": "ajouter", "id": "c6-1", "apres": "n27", "midi": 61, "duree": 0.5},
             {"geste": "supprimer", "id": "n28"},
             {"geste": "ajouter", "id": "c6-2", "apres": "c6-1", "midi": 70, "duree": 0.75},
             {"geste": "ajouter", "id": "c6-3", "apres": "c6-2", "midi": 60, "duree": 0.25})
    right = [(n["id"], n["midi"], n["debut"], n["duree"]) for n in notes(fake, 6) if n["main"] == "droite"]
    assert right == [("n25", 66, 20, 1), ("n27", 64, 22, 0.5), ("c6-1", 61, 22.5, 0.5), ("c6-2", 70, 23, 0.75),
                      ("c6-3", 60, 23.75, 0.25)]
    # La main gauche n'a pas bougé, ni la mesure d'après.
    assert [(n["id"], n["debut"], n["duree"]) for n in notes(fake, 6) if n["main"] == "gauche"] == [("n29", 20, 4)]
    assert notes(fake, 7)[0]["debut"] == 24
    assert {d["statut"] for d in read_json(fake / "controle.json")["doutes"]} == {"corrigee"}


def test_ctl_07_in_a_chord_the_duration_changes_for_every_note():
    from atelier.correction import correct as apply
    root = sheet(note("C", 4) + note("E", 4, plus="<chord/>") + note("G", 4))
    apply(root, 1, [{"geste": "changer", "id": "t1-1-2", "duree": 1}, {"geste": "supprimer", "id": "t1-1-1"}])
    parsed = musicxml.read(root, "x")
    assert [(n.id, n.start, n.duration) for n in parsed.notes] == [("t1-1-2", 0, 1), ("t1-1-3", 1, 2)]


def test_ctl_04_a_correction_that_does_not_add_up_leaves_the_doubt(fake, capsys):
    correct(capsys, fake, 6, {"geste": "changer", "id": "n27", "midi": 62})
    doubt, = read_json(fake / "controle.json")["doutes"]
    assert (doubt["statut"], doubt["trouve"]) == ("a_verifier", 3.5)


def test_ctl_09_undo_goes_back_exactly(fake, capsys):
    before = content(fake)
    correct(capsys, fake, 6, {"geste": "changer", "id": "n27", "duree": 1})
    middle = content(fake)
    correct(capsys, fake, 1, {"geste": "supprimer", "id": "n1"})
    assert launch(capsys, "annuler", fake)[0] == 0
    assert content(fake) == middle
    assert launch(capsys, "annuler", fake)[0] == 0
    assert content(fake) == before
    assert launch(capsys, "annuler", fake)[0] == 1


def test_ctl_11_the_ode_has_no_doubt_and_its_damaged_copy_has_one(fake, tmp_path, capsys):
    assert launch(capsys, "importer", ODE, "--vers", tmp_path / "bonne")[0] == 0
    assert read_json(tmp_path / "bonne/controle.json") == {"version": 1, "doutes": []}
    assert [(d["genre"], d["mesure"]) for d in read_json(fake / "controle.json")["doutes"]] == [("rythme", 6)]
