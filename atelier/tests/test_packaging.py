"""L'atelier livré avec l'app. L'installeur, lui, est essayé pour de vrai par la CI Windows."""
import json
import subprocess
import sys
from pathlib import Path

import pytest
from test_atelier import ODE, content

ROOT = Path(__file__).resolve().parents[2]
INSTALLER = (ROOT / "installation/tok.iss").read_text(encoding="utf-8")
TRIAL = (ROOT / "installation/try.ps1").read_text(encoding="utf-8")
CI = (ROOT / ".github/workflows/ci.yml").read_text(encoding="utf-8")


@pytest.fixture(scope="module")
def app(tmp_path_factory):
    app = tmp_path_factory.mktemp("app")
    subprocess.run([sys.executable, ROOT / "tools/package_app.py", app], check=True, stdout=subprocess.DEVNULL)
    return app


def test_ins_01_the_bundled_atelier_runs_without_python(app, tmp_path):
    executable = next((app / "atelier").glob("atelier*"))
    book = subprocess.run([executable, "importer", ODE, "--vers", tmp_path / "ode"], env={}, cwd=tmp_path,
                           capture_output=True, check=True)
    assert json.loads(book.stdout.splitlines()[-1])["etape"] == "fini"
    assert content(tmp_path / "ode") == content(ROOT / "app/assets/morceaux/ode-a-la-joie")


def test_ins_02_the_ci_builds_the_installer_and_tries_the_bundled_atelier():
    stages = [CI.index(e) for e in ("flutter build windows", "tools/package_app.py", "installation/tok.iss",
                                    "installation/try.ps1", "tok-installeur")]
    assert stages == sorted(stages)
    assert r"atelier\atelier.exe" in TRIAL


def test_ins_03_installing_needs_no_administrator():
    assert "PrivilegesRequired=lowest" in INSTALLER
    assert "/CURRENTUSER" in TRIAL


def test_ins_04_ins_05_data_live_outside_the_app_folder():
    composition = (ROOT / "app/lib/composition/composition.dart").read_text(encoding="utf-8")
    assert "getApplicationSupportDirectory()" in composition
    # Le nom du dossier vient de Runner.rc : le changer ferait perdre leurs données aux utilisateurs.
    resources = (ROOT / "app/windows/runner/Runner.rc").read_text(encoding="utf-8", errors="replace")
    assert 'VALUE "CompanyName", "fr.tok"' in resources and 'VALUE "ProductName", "Tok"' in resources
    assert "[UninstallDelete]" not in INSTALLER
    for message in ("ConfirmUninstall", "UninstalledAll"):
        line = next(l for l in INSTALLER.splitlines() if l.startswith(f"fr.{message}="))
        assert "Tes morceaux, tes prises et tes réglages" in line
    assert "une mise à jour garde les réglages" in TRIAL and "les données restent" in TRIAL


def test_ins_06_licenses_and_credits_are_bundled(app):
    licenses = {f.name: f.read_text(encoding="utf-8") for f in (app / "licences").iterdir()}
    for name, text in (("Tok (AGPL", "GNU AFFERO"), ("Sons", "Alexander Holm"), ("Verovio", "LESSER GENERAL"),
                       ("Onest", "SIL OPEN FONT"), ("Python", "PYTHON SOFTWARE FOUNDATION")):
        assert any(n.startswith(name) and text in t for n, t in licenses.items()), name


def test_ins_07_the_ci_shows_the_installer_size():
    assert "Taille de l'installeur" in CI
