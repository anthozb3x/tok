#!/usr/bin/env python3
"""Vérifie le projet : architecture, code en double, exigences, formatage, analyse et tests.

python outils/verifier.py                 vérification générale (specs « fait » comprises)
python outils/verifier.py --spec 06       la même chose, plus toutes les exigences de la spec 06
python outils/verifier.py --rapide        sans formatage, analyse ni tests
python outils/verifier.py --reste         affiche les specs à faire, code 0 s'il n'en reste aucune
"""
import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path

RACINE = Path(__file__).resolve().parent.parent
IGNORES = {".dart_tool", "build", ".git", "node_modules", ".venv", "__pycache__", "ephemeral"}
EXIGENCE = re.compile(r"^- \*\*([A-Z]{3}-\d{2})\*\*", re.M)
ID = re.compile(r"\b[A-Z]{3}-\d{2}\b")
IMPORT = re.compile(r"""^\s*(?:import|export)\s+['"]([^'"]+)['"]""", re.M)
TEST_DART = re.compile(r"""\b(?:test|testWidgets|testGoldens|group)\s*\(\s*(?:'([^'\n]*)'|"([^"\n]*)")""")
TEST_PY = re.compile(r"def (test_\w+)")
IGNORE_TEST = re.compile(r"\bskip\s*:\s*(?!false|null)|@Skip|pytest\.mark\.(?:skip|xfail)|pytest\.skip\(")
COULEUR = re.compile(r"\bColors\.(?!transparent)\w+|\bColor\(0x")

DART_PUR = {"dart:core", "dart:math", "dart:async", "dart:collection"}
STYLE_ECRAN = re.compile(r"\b(TextStyle|BoxDecoration|BorderRadius|CustomPaint|CustomPainter|ElevatedButton|TextButton|"
                         r"OutlinedButton|FilledButton|IconButton|Switch|Slider|Card|Scaffold|AppBar)\b\s*(?:\.\w+)?\(")
GENERES = (".g.dart", ".freezed.dart", ".gr.dart")
LIGNES_MAX, BLOC = 300, 10
INTERNES = {"tok_domaine", "tok_application", "tok_infra", "tok_design"}


def fichiers(base, motif):
    if not base.exists():
        return []
    return [f for f in base.rglob(motif) if not IGNORES & set(f.relative_to(RACINE).parts)]


def paquet(cible):
    return cible[8:].split("/")[0] if cible.startswith("package:") else None


def architecture():
    fautes = []

    def regle(base, interdit, raison):
        for f in fichiers(RACINE / base, "*.dart"):
            for cible in IMPORT.findall(f.read_text(encoding="utf-8")):
                if interdit(cible):
                    fautes.append(f"{f.relative_to(RACINE)} importe {cible} : {raison}")

    def hors_pur(autorises):
        def test(c):
            if c.startswith("dart:"):
                return c not in DART_PUR
            p = paquet(c)
            return p is not None and p not in autorises
        return test

    regle("packages/tok_domaine/lib", hors_pur({"tok_domaine", "meta"}), "le domaine est en Dart pur")
    regle("packages/tok_application/lib", hors_pur({"tok_application", "tok_domaine", "meta"}),
          "l'application ne connaît que le domaine")
    regle("packages/tok_infra/lib", lambda c: paquet(c) in {"tok_application", "tok_design"},
          "l'infrastructure ne connaît que le domaine")
    regle("packages/tok_design/lib", lambda c: paquet(c) in INTERNES - {"tok_design"},
          "le design ne connaît ni le domaine ni l'infrastructure")
    regle("app/lib/fonctions", lambda c: paquet(c) == "tok_infra" or c == "dart:io",
          "la présentation passe par les cas d'usage")

    for f in fichiers(RACINE / "app/lib/fonctions", "*_view_model.dart"):
        for cible in IMPORT.findall(f.read_text(encoding="utf-8")):
            if paquet(cible) == "flutter" or cible.endswith("_vue.dart"):
                fautes.append(f"{f.relative_to(RACINE)} importe {cible} : un ViewModel ne connaît pas la Vue")
    for f in fichiers(RACINE / "app/lib/fonctions", "*_vue.dart"):
        for cible in IMPORT.findall(f.read_text(encoding="utf-8")):
            if paquet(cible) == "tok_application":
                fautes.append(f"{f.relative_to(RACINE)} importe {cible} : une Vue passe par son ViewModel")
    for f in fichiers(RACINE / "app/lib", "*.dart"):
        if COULEUR.search(f.read_text(encoding="utf-8")):
            fautes.append(f"{f.relative_to(RACINE)} : couleur écrite en dur, utiliser les tons de tok_design")
    return fautes


def lignes_utiles(texte):
    """Les lignes qui comptent, sans commentaires ni imports. Textes et nombres sont remplacés : une copie retouchée se voit."""
    for n, ligne in enumerate(texte.splitlines(), 1):
        l = re.sub(r"\s+", " ", ligne.strip())
        if not re.search(r"\w", l) or l.startswith(("//", "#", "import ", "export ", "from ", "part ", "library ")):
            continue
        l = re.sub(r"'(?:[^'\\]|\\.)*'|\"(?:[^\"\\]|\\.)*\"", "T", l)
        yield n, re.sub(r"\b\d[\w.]*", "0", l)


def proprete():
    fautes, vus = [], {}
    sources = [f for base in ("app/lib", "packages", "atelier") for m in ("*.dart", "*.py") for f in fichiers(RACINE / base, m)]
    for f in sorted(set(sources)):
        nom = f.relative_to(RACINE)
        if nom.name.endswith(GENERES) or {"test", "tests"} & set(nom.parts):
            continue
        texte = f.read_text(encoding="utf-8")
        total = len(texte.splitlines())
        if total > LIGNES_MAX:
            fautes.append(f"{nom} fait {total} lignes, au plus {LIGNES_MAX} : à découper")
        if nom.parts[:3] == ("app", "lib", "fonctions"):
            for motif in sorted({m[1] for m in STYLE_ECRAN.finditer(texte)}):
                fautes.append(f"{nom} utilise {motif} : un écran assemble les widgets de tok_design")
        lignes, fin = list(lignes_utiles(texte)), 0
        for i in range(len(lignes) - BLOC + 1):
            cle = tuple(l for _, l in lignes[i:i + BLOC])
            ici = (nom, lignes[i][0])
            ailleurs = vus.setdefault(cle, ici)
            if ailleurs != ici and ici[1] > fin:
                fin = lignes[i + BLOC - 1][0]
                fautes.append(f"{nom}:{ici[1]} répète {ailleurs[0]}:{ailleurs[1]} : à mettre en commun")
    return fautes


def specs():
    return {d.name[:2]: d for d in sorted((RACINE / "docs/specs").iterdir()) if d.is_dir()}


def etats():
    texte = (RACINE / "docs/ETAT.md").read_text(encoding="utf-8")
    return dict(re.findall(r"^\|\s*(\d{2})\s*\|.*\|\s*(à faire|en cours|fait|bloqué)\s*\|\s*$", texte, re.M))


def couverts():
    noms, ignores = set(), []
    for base in ("app", "packages", "atelier"):
        for motif, expr in (("*_test.dart", TEST_DART), ("test_*.py", TEST_PY)):
            for f in fichiers(RACINE / base, motif):
                texte = f.read_text(encoding="utf-8")
                if IGNORE_TEST.search(texte):
                    ignores.append(str(f.relative_to(RACINE)))
                for m in expr.finditer(texte):
                    nom = next(g for g in m.groups() if g is not None)
                    noms |= set(ID.findall(nom.upper().replace("_", "-")))
    return noms, ignores


def exigences(cibles):
    noms, ignores = couverts()
    humains = set(ID.findall((RACINE / "docs/A_TESTER.md").read_text(encoding="utf-8")))
    fautes = [f"{f} contient un test ignoré" for f in ignores]
    for n in cibles:
        dossier = specs()[n]
        ids = EXIGENCE.findall((dossier / "spec.md").read_text(encoding="utf-8"))
        tests = [i for i in ids if i in noms]
        reste = [i for i in ids if i not in noms and i not in humains]
        print(f"  spec {n} : {len(tests)} testées, {len([i for i in ids if i in humains and i not in noms])} "
              f"pour un humain, {len(reste)} sans preuve, sur {len(ids)}")
        if reste:
            fautes.append(f"spec {n}, sans test : {', '.join(reste)}")
        for nom in ("plan.md", "taches.md"):
            if not (dossier / nom).exists():
                fautes.append(f"spec {n} : {nom} manque")
        taches = dossier / "taches.md"
        if taches.exists() and "- [ ]" in taches.read_text(encoding="utf-8"):
            fautes.append(f"spec {n} : des tâches ne sont pas cochées")
    return fautes


def commande(titre, args, ou=RACINE):
    exe = shutil.which(args[0])
    if not exe:
        return [f"{titre} : {args[0]} est introuvable"]
    print(f"\n== {titre}", flush=True)
    return [] if subprocess.run([exe, *args[1:]], cwd=ou).returncode == 0 else [f"{titre} : échec"]


def code():
    fautes = []
    if not (RACINE / "pubspec.yaml").exists():
        return ["pas encore de projet Flutter : commencer par la spec 00"]
    fautes += commande("dépendances", ["flutter", "pub", "get"])
    dossiers = [d for d in ("app", "packages") if (RACINE / d).exists()]
    fautes += commande("formatage", ["dart", "format", "--output=none", "--set-exit-if-changed", *dossiers])
    fautes += commande("analyse", ["flutter", "analyze", "--fatal-infos"])
    for d in [RACINE / "app", *sorted((RACINE / "packages").glob("*"))]:
        if (d / "test").exists():
            fautes += commande(f"tests {d.name}", ["flutter", "test"], d)
    if (RACINE / "atelier/tests").exists():
        fautes += commande("tests atelier", [sys.executable, "-m", "pytest", "-q"], RACINE / "atelier")
    return fautes


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--spec", choices=sorted(specs()))
    p.add_argument("--rapide", action="store_true")
    p.add_argument("--reste", action="store_true")
    a = p.parse_args()
    e = etats()
    if set(e) != set(specs()):
        print("docs/ETAT.md ne correspond pas aux specs :", sorted(set(e) ^ set(specs())))
        return 2
    if a.reste:
        ouvertes = [n for n, s in e.items() if s in ("à faire", "en cours")]
        print("Reste :", ", ".join(ouvertes) or "rien")
        return 1 if ouvertes else 0
    cibles = sorted({n for n, s in e.items() if s == "fait"} | ({a.spec} if a.spec else set()))
    print("== architecture, propreté et exigences")
    fautes = architecture() + proprete() + exigences(cibles)
    if not a.rapide:
        fautes += code()
    print()
    for f in fautes:
        print("ÉCHEC", f)
    print("Tout est bon." if not fautes else f"{len(fautes)} problème(s).")
    return 1 if fautes else 0


if __name__ == "__main__":
    sys.exit(main())
