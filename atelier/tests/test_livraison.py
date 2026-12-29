"""L'atelier livré avec l'app. L'installeur, lui, est essayé pour de vrai par la CI Windows."""
import json
import subprocess
import sys
from pathlib import Path

import pytest
from test_atelier import ODE, contenu

RACINE = Path(__file__).resolve().parents[2]
INSTALLEUR = (RACINE / "installation/tok.iss").read_text(encoding="utf-8")
ESSAI = (RACINE / "installation/essayer.ps1").read_text(encoding="utf-8")
CI = (RACINE / ".github/workflows/ci.yml").read_text(encoding="utf-8")


@pytest.fixture(scope="module")
def app(tmp_path_factory):
    app = tmp_path_factory.mktemp("app")
    subprocess.run([sys.executable, RACINE / "outils/livrer.py", app], check=True, stdout=subprocess.DEVNULL)
    return app


def test_ins_01_l_atelier_livre_marche_sans_python(app, tmp_path):
    executable = next((app / "atelier").glob("atelier*"))
    livre = subprocess.run([executable, "importer", ODE, "--vers", tmp_path / "ode"], env={}, cwd=tmp_path,
                           capture_output=True, check=True)
    assert json.loads(livre.stdout.splitlines()[-1])["etape"] == "fini"
    assert contenu(tmp_path / "ode") == contenu(RACINE / "app/assets/morceaux/ode-a-la-joie")


def test_ins_02_la_ci_construit_l_installeur_et_essaie_l_atelier_livre():
    etapes = [CI.index(e) for e in ("flutter build windows", "outils/livrer.py", "installation/tok.iss",
                                    "installation/essayer.ps1", "tok-installeur")]
    assert etapes == sorted(etapes)
    assert r"atelier\atelier.exe" in ESSAI


def test_ins_03_l_installation_se_passe_d_administrateur():
    assert "PrivilegesRequired=lowest" in INSTALLEUR
    assert "/CURRENTUSER" in ESSAI


def test_ins_04_ins_05_les_donnees_vivent_hors_du_dossier_de_l_app():
    composition = (RACINE / "app/lib/composition/composition.dart").read_text(encoding="utf-8")
    assert "getApplicationSupportDirectory()" in composition
    # Le nom du dossier vient de Runner.rc : le changer ferait perdre leurs données aux utilisateurs.
    ressources = (RACINE / "app/windows/runner/Runner.rc").read_text(encoding="utf-8", errors="replace")
    assert 'VALUE "CompanyName", "fr.tok"' in ressources and 'VALUE "ProductName", "Tok"' in ressources
    assert "[UninstallDelete]" not in INSTALLEUR
    for message in ("ConfirmUninstall", "UninstalledAll"):
        ligne = next(l for l in INSTALLEUR.splitlines() if l.startswith(f"fr.{message}="))
        assert "Tes morceaux, tes prises et tes réglages" in ligne
    assert "une mise à jour garde les réglages" in ESSAI and "les données restent" in ESSAI


def test_ins_06_les_licences_et_les_credits_sont_livres(app):
    licences = {f.name: f.read_text(encoding="utf-8") for f in (app / "licences").iterdir()}
    for nom, texte in (("Tok (AGPL", "GNU AFFERO"), ("Sons", "Alexander Holm"), ("Verovio", "LESSER GENERAL"),
                       ("Onest", "SIL OPEN FONT"), ("Python", "PYTHON SOFTWARE FOUNDATION")):
        assert any(n.startswith(nom) and texte in t for n, t in licences.items()), nom


def test_ins_07_la_ci_affiche_la_taille_de_l_installeur():
    assert "Taille de l'installeur" in CI
