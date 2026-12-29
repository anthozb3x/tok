import json
import re
import subprocess
import sys
from pathlib import Path

import cairosvg
import pytest
import verovio
from test_atelier import ID_NOTE, ODE, contenu, lancer, lire_json

RACINE = Path(__file__).resolve().parents[2]
PAGE = ('<score-partwise><part><measure><attributes><divisions>{d}</divisions><key><fifths>1</fifths></key><time><beats>4'
        "</beats><beat-type>4</beat-type></time><clef><sign>G</sign><line>2</line></clef></attributes>{m}</measure></part>"
        "</score-partwise>")
NOTE = ("<note><pitch><step>{}</step><alter>{}</alter><octave>4</octave></pitch><duration>{}</duration><voice>1</voice>"
        "</note>")

# Un faux module : il écrit les pages qu'on lui a préparées à côté des images.
FAUX = """
import json, pathlib, shutil, sys
vers, images = pathlib.Path(sys.argv[2]), sys.argv[3:]
for rang, image in enumerate(images, 1):
    print(json.dumps({"etape": "photo", "fait": rang, "total": len(images)}), flush=True)
    page = pathlib.Path(image).with_suffix(".musicxml")
    if page.exists():
        shutil.copy(page, vers / f"{rang}.musicxml")
"""


@pytest.fixture
def lire(tmp_path, capsys):
    faux = tmp_path / "faux.py"
    faux.write_text(FAUX)

    def lire(*pages, lecteur=(sys.executable, str(faux))):
        images = []
        for rang, page in enumerate(pages, 1):
            image = tmp_path / f"photo{rang}.jpg"
            image.write_bytes(b"image %d" % rang)
            if page:
                image.with_suffix(".musicxml").write_text(page)
            images.append(image)
        return lancer(capsys, "lire-photo", *images, "--vers", tmp_path / "lu", "--lecteur", json.dumps(lecteur))

    return lire


def test_pho_05_des_photos_donnent_un_morceau_normal_avec_ses_doutes(lire, tmp_path):
    juste = PAGE.format(d=1, m=NOTE.format("G", 0, 4))
    bizarre = PAGE.format(d=1, m=NOTE.format("A", -1, 3))
    code, lignes = lire(juste, bizarre, juste)
    assert code == 0
    assert {"etape": "photo", "fait": 2, "total": 3} in lignes
    lu = tmp_path / "lu"
    assert (lu / "photos/02.jpg").read_bytes() == b"image 2"
    assert {"source.musicxml", "morceau.json", "ruban/01.svg", "passages/01.svg"} <= contenu(lu).keys()
    controle = lire_json(lu / "controle.json")
    assert controle["pages"] == [1, 2, 3]
    assert sorted((d["genre"], d["mesure"]) for d in controle["doutes"]) == [("alteration", 2), ("rythme", 2)]


def test_pho_06_les_pages_se_suivent_dans_un_seul_morceau(lire, tmp_path):
    # La deuxième page compte plus finement : ses durées restent justes.
    code, _ = lire(PAGE.format(d=1, m=NOTE.format("G", 0, 4)), None, PAGE.format(d=4, m=NOTE.format("A", 0, 8) * 2))
    assert code == 0
    morceau = lire_json(tmp_path / "lu/morceau.json")
    assert [(m["numero"], m["debut"]) for m in morceau["mesures"]] == [(1, 0), (2, 4)]
    assert [(n["mesure"], n["debut"], n["duree"]) for n in morceau["notes"]] == [(1, 0, 4), (2, 4, 2), (2, 6, 2)]
    source = (tmp_path / "lu/source.musicxml").read_text(encoding="utf-8")
    assert re.findall(r'<measure number="(\d+)"', source) == ["1", "2"]
    # La clé et l'armure ne sont pas réécrites à chaque page.
    assert source.count("<clef>") == source.count("<key>") == 1
    # La page sans portée ne compte pas de mesure.
    assert lire_json(tmp_path / "lu/controle.json")["pages"] == [1, 2, 2]


def test_pho_08_une_photo_illisible_n_ajoute_rien(lire, tmp_path):
    for page in (None, "<score-partwise><part><measure/></part></score-partwise>"):
        code, lignes = lire(page)
        assert (code, lignes[-1]["erreur"]) == (1, "photoIllisible")
    code, lignes = lire(None, lecteur=["/absent"])
    assert lignes[-1]["erreur"] == "modulePhotoAbsent"
    code, lignes = lire(None, lecteur=[sys.executable, "-c", "raise SystemExit('panne')"])
    assert (lignes[-1]["erreur"], lignes[-1]["detail"].strip()) == ("photoIllisible", "panne")
    assert not (tmp_path / "lu").exists()


def test_pho_09_une_image_propre_de_l_ode_retrouve_ses_hauteurs(tmp_path, capsys):
    """Avec le vrai module : deux pages dessinées par Verovio, puis relues."""
    subprocess.run([sys.executable, RACINE / "outils/module_photo.py", "preparer"], check=True)
    environnement = RACINE / "atelier/photo/.venv"
    python = environnement / ("Scripts/python.exe" if sys.platform == "win32" else "bin/python")
    images = []
    for rang, mesures in enumerate(("1-8", "9-16"), 1):
        outil = verovio.toolkit()
        outil.setOptions({"breaks": "auto", "pageWidth": 1400, "adjustPageHeight": True, "header": "none", "footer": "none"})
        outil.select({"measureRange": mesures})
        outil.loadData(ODE.read_text(encoding="utf-8"))
        images.append(tmp_path / f"page{rang}.png")
        cairosvg.svg2png(bytestring=outil.renderToSVG(1).encode(), write_to=str(images[-1]), output_width=1800,
                         background_color="white")
    code, lignes = lancer(capsys, "lire-photo", *images, "--vers", tmp_path / "lu", "--lecteur",
                          json.dumps([str(python), str(RACINE / "atelier/photo/lecteur.py")]))
    assert code == 0, lignes
    lu, attendu = (lire_json(d / "morceau.json") for d in (tmp_path / "lu", RACINE / "app/assets/morceaux/ode-a-la-joie"))
    assert len(lu["mesures"]) == 16

    def hauteurs(morceau):
        return [(n["mesure"], n["main"], n["debut"], n["midi"]) for n in morceau["notes"]]

    justes = len(set(hauteurs(lu)) & set(hauteurs(attendu)))
    assert justes / 81 >= 0.95, f"{justes} hauteurs sur 81"
    dessines = {i for f in (tmp_path / "lu/ruban").iterdir() for i in ID_NOTE.findall(f.read_text(encoding="utf-8"))}
    assert dessines == {n["id"] for n in lu["notes"]}
