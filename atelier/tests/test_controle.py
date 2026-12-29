import json

import jsonschema
import pytest
from test_atelier import ID_NOTE, ODE, SCHEMA, contenu, lancer, lire_json

from atelier import musicxml
from atelier.controle import controler

ATTRIBUTS = ("<attributes><divisions>2</divisions><key><fifths>{}</fifths></key>"
             "<time><beats>4</beats><beat-type>4</beat-type></time></attributes>")


def note(pas="C", duree=8, voix=1, altere=0, plus=""):
    return (f"<note>{plus}<pitch><step>{pas}</step><alter>{altere}</alter><octave>4</octave></pitch>"
            f"<duration>{duree}</duration><voice>{voix}</voice></note>")


def partition(*mesures, quintes=0):
    corps = "".join(f"<measure>{ATTRIBUTS.format(quintes) if i == 0 else ''}{m}</measure>" for i, m in enumerate(mesures))
    racine = musicxml.ouvrir(f"<score-partwise><part>{corps}</part></score-partwise>".encode(), ".xml")
    musicxml.identifier(racine)
    return racine


def doutes(*mesures, photo=False, quintes=0):
    return controler(partition(*mesures, quintes=quintes), photo)


@pytest.fixture
def fausse(tmp_path, capsys):
    """L'Ode avec une noire lue comme une croche, mesure 6."""
    source = tmp_path / "fausse.musicxml"
    texte = ODE.read_text(encoding="utf-8")
    avant = '<note id="n27"><pitch><step>E</step><octave>4</octave></pitch><duration>2</duration>'
    assert avant in texte
    source.write_text(texte.replace(avant, avant.replace(">2<", ">1<")), encoding="utf-8")
    assert lancer(capsys, "importer", source, "--vers", tmp_path / "ode")[0] == 0
    return tmp_path / "ode"


def corriger(capsys, dossier, mesure, *gestes):
    code, lignes = lancer(capsys, "corriger", dossier, "--mesure", mesure, "--gestes", json.dumps(gestes))
    assert code == 0, lignes


def notes(dossier, mesure):
    return [n for n in lire_json(dossier / "morceau.json")["notes"] if n["mesure"] == mesure]


def test_ctl_01_une_voix_trop_courte_ou_trop_longue_cree_un_doute_rythme():
    pleine, deux_voix = note(), note(voix=1) + "<backup><duration>8</duration></backup>"
    assert doutes(pleine, note(duree=7), pleine) == [
        {"genre": "rythme", "mesure": 2, "main": "droite", "statut": "a_verifier", "trouve": 3.5, "attendu": 4}]
    assert [d["trouve"] for d in doutes(pleine, note(duree=9), pleine)] == [4.5]
    # Une deuxième voix peut s'arrêter avant la fin, mais pas déborder.
    assert doutes(pleine, deux_voix + note(duree=4, voix=2), pleine) == []
    assert [d["trouve"] for d in doutes(pleine, deux_voix + note(duree=10, voix=2), pleine)] == [5]
    # Les petites notes et les accords ne comptent pas en plus.
    assert doutes(pleine, "<note><grace/><pitch><step>C</step><octave>4</octave></pitch></note>" + pleine
                  + note("E", plus="<chord/>"), pleine) == []


def test_ctl_02_une_levee_et_sa_fin_ne_creent_pas_de_doute():
    pleine = note()
    assert doutes(note(duree=2), pleine, note(duree=6)) == []
    assert doutes(note(duree=2), pleine, pleine) == []
    # Une fin trop courte sans levée reste un doute, comme une levée qui ne s'accorde pas.
    assert [d["mesure"] for d in doutes(pleine, pleine, note(duree=6))] == [3]
    assert [d["mesure"] for d in doutes(note(duree=2), pleine, note(duree=5))] == [1, 3]


def test_ctl_03_une_alteration_isolee_cree_un_doute_pour_une_photo():
    pleine, diese = note(), note("G", altere=1)
    assert doutes(pleine, diese, pleine) == []
    seul = doutes(pleine, diese, pleine, photo=True)
    assert [(d["genre"], d["mesure"], d["note"]) for d in seul] == [("alteration", 2, "t1-2-1")]
    # Deux fois la même, c'est voulu. Dans la tonalité aussi.
    assert doutes(pleine, diese, diese, photo=True) == []
    assert doutes(note("G"), note("F", altere=1), note("G"), photo=True, quintes=1) == []
    assert len(doutes(note("G"), note("F"), note("G"), photo=True, quintes=1)) == 1


def test_ctl_08_une_correction_garde_les_autres_id_et_refait_les_dessins(fausse, capsys):
    avant = {n["id"]: n for n in lire_json(fausse / "morceau.json")["notes"]}
    corriger(capsys, fausse, 6, {"geste": "changer", "id": "n27", "duree": 1})
    morceau = lire_json(fausse / "morceau.json")
    jsonschema.validate(morceau, SCHEMA)
    apres = {n["id"]: n for n in morceau["notes"]}
    assert apres.keys() == avant.keys()
    assert (apres["n27"]["duree"], apres["n28"]["debut"], apres["n30"]["debut"]) == (1, 23, 24)
    assert lire_json(fausse / "controle.json")["doutes"][0]["statut"] == "corrigee"
    for genre in ("ruban", "passages"):
        dessines = [i for f in (fausse / genre).iterdir() for i in ID_NOTE.findall(f.read_text(encoding="utf-8"))]
        assert sorted(dessines) == sorted(apres)


def test_ctl_07_changer_mettre_un_silence_ajouter_et_supprimer(fausse, capsys):
    corriger(capsys, fausse, 6, {"geste": "changer", "id": "n25", "midi": 66},
             {"geste": "silence", "id": "n26"},
             {"geste": "ajouter", "id": "c6-1", "apres": "n27", "midi": 61, "duree": 0.5},
             {"geste": "supprimer", "id": "n28"},
             {"geste": "ajouter", "id": "c6-2", "apres": "c6-1", "midi": 70, "duree": 0.75},
             {"geste": "ajouter", "id": "c6-3", "apres": "c6-2", "midi": 60, "duree": 0.25})
    droite = [(n["id"], n["midi"], n["debut"], n["duree"]) for n in notes(fausse, 6) if n["main"] == "droite"]
    assert droite == [("n25", 66, 20, 1), ("n27", 64, 22, 0.5), ("c6-1", 61, 22.5, 0.5), ("c6-2", 70, 23, 0.75),
                      ("c6-3", 60, 23.75, 0.25)]
    # La main gauche n'a pas bougé, ni la mesure d'après.
    assert [(n["id"], n["debut"], n["duree"]) for n in notes(fausse, 6) if n["main"] == "gauche"] == [("n29", 20, 4)]
    assert notes(fausse, 7)[0]["debut"] == 24
    assert {d["statut"] for d in lire_json(fausse / "controle.json")["doutes"]} == {"corrigee"}


def test_ctl_07_dans_un_accord_la_duree_change_pour_toutes_les_notes():
    from atelier.correction import corriger as appliquer
    racine = partition(note("C", 4) + note("E", 4, plus="<chord/>") + note("G", 4))
    appliquer(racine, 1, [{"geste": "changer", "id": "t1-1-2", "duree": 1}, {"geste": "supprimer", "id": "t1-1-1"}])
    lue = musicxml.lire(racine, "x")
    assert [(n.id, n.debut, n.duree) for n in lue.notes] == [("t1-1-2", 0, 1), ("t1-1-3", 1, 2)]


def test_ctl_04_une_correction_qui_ne_tombe_pas_juste_laisse_le_doute(fausse, capsys):
    corriger(capsys, fausse, 6, {"geste": "changer", "id": "n27", "midi": 62})
    doute, = lire_json(fausse / "controle.json")["doutes"]
    assert (doute["statut"], doute["trouve"]) == ("a_verifier", 3.5)


def test_ctl_09_annuler_revient_exactement_en_arriere(fausse, capsys):
    avant = contenu(fausse)
    corriger(capsys, fausse, 6, {"geste": "changer", "id": "n27", "duree": 1})
    milieu = contenu(fausse)
    corriger(capsys, fausse, 1, {"geste": "supprimer", "id": "n1"})
    assert lancer(capsys, "annuler", fausse)[0] == 0
    assert contenu(fausse) == milieu
    assert lancer(capsys, "annuler", fausse)[0] == 0
    assert contenu(fausse) == avant
    assert lancer(capsys, "annuler", fausse)[0] == 1


def test_ctl_11_l_ode_est_sans_doute_et_sa_copie_abimee_en_a_un(fausse, tmp_path, capsys):
    assert lancer(capsys, "importer", ODE, "--vers", tmp_path / "bonne")[0] == 0
    assert lire_json(tmp_path / "bonne/controle.json") == {"version": 1, "doutes": []}
    assert [(d["genre"], d["mesure"]) for d in lire_json(fausse / "controle.json")["doutes"]] == [("rythme", 6)]
