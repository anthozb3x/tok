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
from atelier.commande import principal
from atelier.partition import decrire

RACINE = Path(__file__).resolve().parents[2]
ODE = RACINE / "morceaux/ode-a-la-joie/source.musicxml"
LIVRE = RACINE / "app/assets/morceaux/ode-a-la-joie"
SCHEMA = json.loads((RACINE / "atelier/atelier/morceau.schema.json").read_text(encoding="utf-8"))
ID_NOTE = re.compile(r'<g id="([^"]+)" class="(?:note|note [^"]*)"')


def lancer(capsys, *arguments):
    code = principal([str(a) for a in arguments])
    return code, [json.loads(ligne) for ligne in capsys.readouterr().out.splitlines()]


def contenu(dossier):
    return {str(f.relative_to(dossier)): f.read_bytes() for f in sorted(dossier.rglob("*")) if f.is_file()}


def lire_json(chemin):
    return json.loads(chemin.read_text(encoding="utf-8"))


def fichier_midi(piste):
    octets = bytes([*piste, 0, 0xFF, 0x2F, 0])
    return b"MThd\0\0\0\6\0\1\0\1\0\x60MTrk" + len(octets).to_bytes(4, "big") + octets


@pytest.fixture
def ode(tmp_path, capsys):
    dossier = tmp_path / "ode"
    assert lancer(capsys, "importer", ODE, "--vers", dossier)[0] == 0
    return dossier


def test_ate_01_importer_cree_le_dossier_prevu(ode, tmp_path, capsys):
    attendus = {"source.musicxml", "morceau.json", "controle.json"} | {
        f"{genre}/0{i}.svg" for genre in ("ruban", "passages") for i in range(1, 5)}
    assert {c.replace("\\", "/") for c in contenu(ode)} == attendus

    mxl = tmp_path / "ode.mxl"
    with zipfile.ZipFile(mxl, "w") as archive:
        archive.writestr("META-INF/container.xml",
                         '<container><rootfiles><rootfile full-path="a.xml"/></rootfiles></container>')
        archive.writestr("a.xml", ODE.read_bytes())
    assert lancer(capsys, "importer", mxl, "--vers", tmp_path / "mxl")[0] == 0
    assert contenu(tmp_path / "mxl") == contenu(ode)


def test_ate_02_chaque_note_a_un_id_unique_et_les_anciens_restent():
    racine = musicxml.ouvrir(
        b'<score-partwise><part><measure><note id="a"/><note/><note id="t1-1-2"/><note id="a"/></measure>'
        b"<measure><note/></measure></part></score-partwise>", ".musicxml")
    musicxml.identifier(racine)
    ids = [n.get("id") for n in racine.iter("note")]
    assert ids == ["a", "t1-1-2x", "t1-1-2", "t1-1-4", "t1-2-1"]
    musicxml.identifier(racine)
    assert [n.get("id") for n in racine.iter("note")] == ids


def test_ate_03_chaque_passage_est_dessine_en_ruban_et_en_page(ode):
    for i in range(1, 5):
        ruban, page = ((ode / genre / f"0{i}.svg").read_text(encoding="utf-8") for genre in ("ruban", "passages"))
        assert len(re.findall('class="system"', ruban)) == 1
        assert len(re.findall('class="system"', page)) == 2
        assert set(ID_NOTE.findall(ruban)) == set(ID_NOTE.findall(page))


def test_ate_04_les_81_id_sont_dans_les_dessins_et_aucun_autre(ode):
    connus = {n["id"] for n in lire_json(ode / "morceau.json")["notes"]}
    assert len(connus) == 81
    for genre in ("ruban", "passages"):
        dessines = [i for f in (ode / genre).iterdir() for i in ID_NOTE.findall(f.read_text(encoding="utf-8"))]
        assert sorted(dessines) == sorted(connus)


def test_ate_05_morceau_json_respecte_le_schema(ode):
    morceau = lire_json(ode / "morceau.json")
    jsonschema.validate(morceau, SCHEMA)
    assert morceau["version"] == 1
    with pytest.raises(jsonschema.ValidationError):
        jsonschema.validate(morceau | {"notes": [morceau["notes"][0] | {"midi": 200}]}, SCHEMA)


def test_ate_06_l_avancement_et_les_erreurs_sortent_en_json(tmp_path, capsys):
    code, lignes = lancer(capsys, "importer", ODE, "--vers", tmp_path / "ode")
    assert code == 0
    assert {"etape": "dessin", "fait": 3, "total": 8} in lignes
    assert lignes[-1] == {"etape": "fini", "fait": 1, "total": 1}
    faux = tmp_path / "faux.musicxml"
    for texte, erreur in (("<html/>", "illisible"), ("bonjour", "illisible"), ("", "vide"),
                          ("<score-partwise><part><measure/></part></score-partwise>", "sansNote")):
        faux.write_text(texte)
        code, lignes = lancer(capsys, "importer", faux, "--vers", tmp_path / "faux")
        assert (code, lignes[-1]["erreur"]) == (1, erreur)
        assert lignes[-1]["message"].endswith(".")
    code, lignes = lancer(capsys, "importer", tmp_path / "a.pdf", "--vers", tmp_path / "faux")
    assert lignes[-1]["erreur"] == "formatInconnu"


def test_ate_07_un_echec_ne_laisse_rien_et_ne_touche_a_rien(ode, tmp_path, capsys, monkeypatch):
    avant = contenu(ode)
    code, lignes = lancer(capsys, "importer", ODE, "--vers", ode)
    assert (code, lignes[-1]["erreur"]) == (1, "existeDeja")

    # Une panne au milieu de l'écriture, pendant un remplacement.
    def panne(dossier, fichiers):
        (dossier / "morceau.json").write_text("{")
        raise OSError("disque plein")

    monkeypatch.setattr("atelier.morceaux.ecrire", panne)
    for geste in (["importer", ODE, "--vers", ode, "--remplacer"], ["importer", ODE, "--vers", tmp_path / "neuf"],
                  ["redessiner", ode]):
        with pytest.raises(OSError):
            lancer(capsys, *geste)
    assert contenu(ode) == avant
    assert [d.name for d in tmp_path.iterdir()] == ["ode"]


def test_ate_08_redessiner_refait_les_dessins_sans_changer_les_id(ode, capsys):
    avant = contenu(ode)
    (ode / "ruban/01.svg").write_text("abîmé")
    (ode / "passages/04.svg").unlink()
    assert lancer(capsys, "redessiner", ode)[0] == 0
    assert contenu(ode) == avant


def test_ate_09_un_midi_donne_un_dossier_sans_dessin(tmp_path, capsys):
    source = tmp_path / "valse.mid"
    source.write_bytes(fichier_midi([0, 0x90, 60, 80, 96, 60, 0, 0, 48, 80, 96, 48, 0]))
    assert lancer(capsys, "importer", source, "--vers", tmp_path / "valse")[0] == 0
    morceau = lire_json(tmp_path / "valse/morceau.json")
    jsonschema.validate(morceau, SCHEMA)
    assert (morceau["titre"], morceau["dessins"], morceau["tempo"]) == ("valse", False, 120)
    assert [(n["midi"], n["main"], n["debut"]) for n in morceau["notes"]] == [(60, "droite", 0), (48, "gauche", 1)]
    assert sorted(contenu(tmp_path / "valse")) == ["controle.json", "morceau.json", "source.mid"]


def test_ate_10_l_import_de_l_ode_prend_moins_de_cinq_secondes(tmp_path):
    debut = time.monotonic()
    subprocess.run([sys.executable, "-m", "atelier", "importer", ODE, "--vers", tmp_path / "ode"],
                   check=True, cwd=RACINE / "atelier", stdout=subprocess.DEVNULL)
    assert time.monotonic() - debut < 5


def test_ate_04_l_ode_livree_avec_l_app_est_a_jour(ode):
    assert contenu(LIVRE) == contenu(ode)


def test_ate_05_liaisons_petites_notes_et_pedale():
    def note(pas, duree, plus=""):
        return f"<note>{plus}<pitch><step>{pas}</step><octave>4</octave></pitch><duration>{duree}</duration></note>"

    pedale = '<direction><direction-type><pedal type="{}"/></direction-type></direction>'
    racine = musicxml.ouvrir(
        ("<score-partwise><part><measure>" + pedale.format("start") + note("C", 4, '<tie type="start"/>')
         + "</measure><measure>" + note("C", 1, '<tie type="stop"/>') + "<note><grace/><pitch><step>D</step>"
         "<octave>4</octave></pitch></note>" + note("E", 3) + pedale.format("stop")
         + "</measure></part></score-partwise>").encode(), ".musicxml")
    musicxml.identifier(racine)
    do, petite, mi = decrire(musicxml.lire(racine, "essai"), True)["notes"]
    assert (do["duree"], do["liees"], do["resonance"]) == (5, ["t1-2-1"], 8)
    assert (petite["petite"], petite["debut"]) == (True, 4.875)
    assert (mi["debut"], mi["duree"]) == (5, 3)


def test_ate_06_un_midi_coupe_ne_fait_jamais_tomber_la_lecture():
    from atelier.echecs import Echec
    entier = fichier_midi([0, 0x90, 60, 80, 96, 60, 0])
    for i in range(1, len(entier)):
        try:
            midi.lire(entier[:i], "x")
        except Echec as e:
            assert e.code == "illisible"
