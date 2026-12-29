#!/usr/bin/env python3
"""Verifies the project: architecture, duplicated code, requirements, formatting, analysis and tests.

python tools/verify.py                 general verification ("fait" specs included)
python tools/verify.py --spec 06       the same, plus every requirement of spec 06
python tools/verify.py --rapide        without formatting, analysis or tests
python tools/verify.py --reste         shows the specs left to do, code 0 if there are none
"""
import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
IGNORED = {".dart_tool", "build", ".git", "node_modules", ".venv", "__pycache__", "ephemeral"}
REQUIREMENT = re.compile(r"^- \*\*([A-Z]{3}-\d{2})\*\*", re.M)
ID = re.compile(r"\b[A-Z]{3}-\d{2}\b")
IMPORT = re.compile(r"""^\s*(?:import|export)\s+['"]([^'"]+)['"]""", re.M)
TEST_DART = re.compile(r"""\b(?:test|testWidgets|testGoldens|group)\s*\(\s*(?:'([^'\n]*)'|"([^"\n]*)")""")
TEST_PY = re.compile(r"def (test_\w+)")
IGNORE_TEST = re.compile(r"\bskip\s*:\s*(?!false|null)|@Skip|pytest\.mark\.(?:skip|xfail)|pytest\.skip\(")
COLOR = re.compile(r"\bColors\.(?!transparent)\w+|\bColor\(0x")

PURE_DART = {"dart:core", "dart:math", "dart:async", "dart:collection"}
SCREEN_STYLE = re.compile(r"\b(TextStyle|BoxDecoration|BorderRadius|CustomPaint|CustomPainter|ElevatedButton|TextButton|"
                         r"OutlinedButton|FilledButton|IconButton|Switch|Slider|Card|Scaffold|AppBar)\b\s*(?:\.\w+)?\(")
GENERATED = (".g.dart", ".freezed.dart", ".gr.dart")
MAX_LINES, BLOCK = 300, 10
INTERNAL = {"tok_domain", "tok_application", "tok_infra", "tok_design"}


def files(base, pattern):
    if not base.exists():
        return []
    return [f for f in base.rglob(pattern) if not IGNORED & set(f.relative_to(ROOT).parts)]


def package(target):
    return target[8:].split("/")[0] if target.startswith("package:") else None


def architecture():
    mistakes = []

    def rule(base, forbidden, reason):
        for f in files(ROOT / base, "*.dart"):
            for target in IMPORT.findall(f.read_text(encoding="utf-8")):
                if forbidden(target):
                    mistakes.append(f"{f.relative_to(ROOT)} importe {target} : {reason}")

    def outside_pure(allowed):
        def test(c):
            if c.startswith("dart:"):
                return c not in PURE_DART
            p = package(c)
            return p is not None and p not in allowed
        return test

    rule("packages/tok_domain/lib", outside_pure({"tok_domain", "meta"}), "le domaine est en Dart pur")
    rule("packages/tok_application/lib", outside_pure({"tok_application", "tok_domain", "meta"}),
          "l'application ne connaît que le domaine")
    rule("packages/tok_infra/lib", lambda c: package(c) in {"tok_application", "tok_design"},
          "l'infrastructure ne connaît que le domaine")
    rule("packages/tok_design/lib", lambda c: package(c) in INTERNAL - {"tok_design"},
          "le design ne connaît ni le domaine ni l'infrastructure")
    rule("app/lib/features", lambda c: package(c) == "tok_infra" or c == "dart:io",
          "la présentation passe par les cas d'usage")

    for f in files(ROOT / "app/lib/features", "*_view_model.dart"):
        for target in IMPORT.findall(f.read_text(encoding="utf-8")):
            if package(target) == "flutter" or target.endswith("_view.dart"):
                mistakes.append(f"{f.relative_to(ROOT)} importe {target} : un ViewModel ne connaît pas la Vue")
    for f in files(ROOT / "app/lib/features", "*_view.dart"):
        for target in IMPORT.findall(f.read_text(encoding="utf-8")):
            if package(target) == "tok_application" or target == "../services.dart":
                mistakes.append(f"{f.relative_to(ROOT)} importe {target} : une Vue passe par son ViewModel")
    for f in files(ROOT / "app/lib", "*.dart"):
        if COLOR.search(f.read_text(encoding="utf-8")):
            mistakes.append(f"{f.relative_to(ROOT)} : couleur écrite en dur, utiliser les tons de tok_design")
    return mistakes


def useful_lines(text):
    """The lines that matter, without comments or imports. Texts and numbers are replaced: a retouched copy shows."""
    for n, line in enumerate(text.splitlines(), 1):
        l = re.sub(r"\s+", " ", line.strip())
        if not re.search(r"\w", l) or l.startswith(("//", "#", "import ", "export ", "from ", "part ", "library ")):
            continue
        l = re.sub(r"'(?:[^'\\]|\\.)*'|\"(?:[^\"\\]|\\.)*\"", "T", l)
        yield n, re.sub(r"\b\d[\w.]*", "0", l)


def cleanliness():
    mistakes, seen = [], {}
    sources = [f for base in ("app/lib", "packages", "atelier") for m in ("*.dart", "*.py") for f in files(ROOT / base, m)]
    for f in sorted(set(sources)):
        name = f.relative_to(ROOT)
        if name.name.endswith(GENERATED) or {"test", "tests"} & set(name.parts):
            continue
        text = f.read_text(encoding="utf-8")
        total = len(text.splitlines())
        if total > MAX_LINES:
            mistakes.append(f"{name} fait {total} lignes, au plus {MAX_LINES} : à découper")
        if name.parts[:3] == ("app", "lib", "features"):
            for pattern in sorted({m[1] for m in SCREEN_STYLE.finditer(text)}):
                mistakes.append(f"{name} utilise {pattern} : un écran assemble les widgets de tok_design")
        lines, end = list(useful_lines(text)), 0
        for i in range(len(lines) - BLOCK + 1):
            key = tuple(l for _, l in lines[i:i + BLOCK])
            here = (name, lines[i][0])
            elsewhere = seen.setdefault(key, here)
            if elsewhere != here and here[1] > end:
                end = lines[i + BLOCK - 1][0]
                mistakes.append(f"{name}:{here[1]} répète {elsewhere[0]}:{elsewhere[1]} : à mettre en commun")
    return mistakes


def specs():
    return {d.name[:2]: d for d in sorted((ROOT / "docs/specs").iterdir()) if d.is_dir()}


def states():
    text = (ROOT / "docs/ETAT.md").read_text(encoding="utf-8")
    return dict(re.findall(r"^\|\s*(\d{2})\s*\|.*\|\s*(à faire|en cours|fait|bloqué)\s*\|\s*$", text, re.M))


def covered():
    names, ignored = set(), []
    for base in ("app", "packages", "atelier"):
        for pattern, expr in (("*_test.dart", TEST_DART), ("test_*.py", TEST_PY)):
            for f in files(ROOT / base, pattern):
                text = f.read_text(encoding="utf-8")
                if IGNORE_TEST.search(text):
                    ignored.append(str(f.relative_to(ROOT)))
                for m in expr.finditer(text):
                    name = next(g for g in m.groups() if g is not None)
                    names |= set(ID.findall(name.upper().replace("_", "-")))
    return names, ignored


def requirements(targets):
    names, ignored = covered()
    humans = set(ID.findall((ROOT / "docs/A_TESTER.md").read_text(encoding="utf-8")))
    mistakes = [f"{f} contient un test ignoré" for f in ignored]
    for n in targets:
        folder = specs()[n]
        ids = REQUIREMENT.findall((folder / "spec.md").read_text(encoding="utf-8"))
        tests = [i for i in ids if i in names]
        remaining = [i for i in ids if i not in names and i not in humans]
        print(f"  spec {n} : {len(tests)} testées, {len([i for i in ids if i in humans and i not in names])} "
              f"pour un humain, {len(remaining)} sans preuve, sur {len(ids)}")
        if remaining:
            mistakes.append(f"spec {n}, sans test : {', '.join(remaining)}")
        for name in ("plan.md", "taches.md"):
            if not (folder / name).exists():
                mistakes.append(f"spec {n} : {name} manque")
        tasks = folder / "taches.md"
        if tasks.exists() and "- [ ]" in tasks.read_text(encoding="utf-8"):
            mistakes.append(f"spec {n} : des tâches ne sont pas cochées")
    return mistakes


def command(title, args, folder=ROOT):
    exe = shutil.which(args[0])
    if not exe:
        return [f"{title} : {args[0]} est introuvable"]
    print(f"\n== {title}", flush=True)
    return [] if subprocess.run([exe, *args[1:]], cwd=folder).returncode == 0 else [f"{title} : échec"]


def code():
    mistakes = []
    if not (ROOT / "pubspec.yaml").exists():
        return ["pas encore de projet Flutter : commencer par la spec 00"]
    mistakes += command("dépendances", ["flutter", "pub", "get"])
    folders = [d for d in ("app", "packages") if (ROOT / d).exists()]
    mistakes += command("formatage", ["dart", "format", "--output=none", "--set-exit-if-changed", *folders])
    mistakes += command("analyse", ["flutter", "analyze", "--fatal-infos"])
    for d in [ROOT / "app", *sorted((ROOT / "packages").glob("*"))]:
        if (d / "test").exists():
            mistakes += command(f"tests {d.name}", ["flutter", "test"], d)
    if (ROOT / "atelier/tests").exists():
        mistakes += command("tests atelier", [sys.executable, "-m", "pytest", "-q"], ROOT / "atelier")
    return mistakes


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--spec", choices=sorted(specs()))
    p.add_argument("--rapide", action="store_true")
    p.add_argument("--reste", action="store_true")
    a = p.parse_args()
    e = states()
    if set(e) != set(specs()):
        print("docs/ETAT.md ne correspond pas aux specs :", sorted(set(e) ^ set(specs())))
        return 2
    if a.reste:
        remaining = [n for n, s in e.items() if s in ("à faire", "en cours")]
        print("Reste :", ", ".join(remaining) or "rien")
        return 1 if remaining else 0
    targets = sorted({n for n, s in e.items() if s == "fait"} | ({a.spec} if a.spec else set()))
    print("== architecture, propreté et exigences")
    mistakes = architecture() + cleanliness() + requirements(targets)
    if not a.rapide:
        mistakes += code()
    print()
    for f in mistakes:
        print("ÉCHEC", f)
    print("Tout est bon." if not mistakes else f"{len(mistakes)} problème(s).")
    return 1 if mistakes else 0


if __name__ == "__main__":
    sys.exit(main())
