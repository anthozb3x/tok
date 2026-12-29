"""Les gestes de l'atelier : importer, redessiner, corriger, annuler."""
import json
import shutil
from pathlib import Path

from atelier import midi, musicxml
from atelier.checkup import TO_CHECK, CORRECTED, VERSION, review
from atelier.correction import correct as apply
from atelier.drawings import draw
from atelier.folder import staging, write, to_json
from atelier.failures import Failure
from atelier.sheet import describe
from atelier.photo import read_pages

SHEETS = {".musicxml", ".xml", ".mxl"}
MIDI = {".mid", ".midi"}


def import_piece(file, folder, report, replace=False):
    file, folder = Path(file), Path(folder)
    if folder.exists() and not replace:
        raise Failure("existeDeja", str(folder))
    extension = file.suffix.lower()
    if extension not in SHEETS | MIDI:
        raise Failure("formatInconnu", extension)
    try:
        octets = file.read_bytes()
    except OSError as e:
        raise Failure("illisible", str(e)) from e
    if not octets:
        raise Failure("vide")

    report("lecture", 0, 1)
    if extension in MIDI:
        doubts = []
        files = {"source.mid": octets, "morceau.json": to_json(describe(midi.read(octets, file.stem), False))}
        report("lecture", 1, 1)
    else:
        root = musicxml.open_score(octets, extension)
        musicxml.identifier(root)
        doubts = review(root)
        files = _prepare(root, file.stem, report)
    files["controle.json"] = to_json({"version": VERSION, "doutes": doubts})
    with staging(folder) as temporary:
        write(temporary, files)


def read_photo(photos, folder, reader, report):
    photos, folder = [Path(p) for p in photos], Path(folder)
    if folder.exists():
        raise Failure("existeDeja", str(folder))
    root, starts = read_pages(photos, reader, report)
    musicxml.identifier(root)
    files = _prepare(root, "Sans titre", report)
    files["controle.json"] = to_json({"version": VERSION, "pages": starts, "doutes": review(root, photo=True)})
    for rank, photo in enumerate(photos, 1):
        files[f"photos/{rank:02}{photo.suffix.lower()}"] = photo.read_bytes()
    with staging(folder) as temporary:
        write(temporary, files)


def redraw(folder, report):
    folder = Path(folder)
    source, piece = _read(folder)
    _redo(folder, _draw(source.decode("utf-8"), len(piece["mesures"]), report))


def correct(folder, measure, gestures, report):
    """Corrige une mesure. L'ancienne version reste dans `avant/`, pour pouvoir annuler."""
    folder = Path(folder)
    source, piece = _read(folder)
    root = musicxml.open_score(source, ".musicxml")
    apply(root, measure, gestures)
    files = _prepare(root, piece["titre"], report, keep=piece)
    checkup = _read_json(folder / "controle.json")
    checkup["doutes"] = _review(checkup["doutes"], measure, review(root))
    rank = len(list((folder / "avant").glob("*.musicxml"))) + 1
    files |= {
        "controle.json": to_json(checkup),
        f"avant/{rank:03}.musicxml": source,
        f"avant/{rank:03}.json": (folder / "controle.json").read_bytes(),
    }
    _redo(folder, files)


def cancel(folder, report):
    """Revient à la partition d'avant la dernière correction."""
    folder = Path(folder)
    _, piece = _read(folder)
    last = max((folder / "avant").glob("*.musicxml"), default=None)
    if last is None:
        raise Failure("illisible", "aucune correction à annuler")
    root = musicxml.open_score(last.read_bytes(), ".musicxml")
    files = _prepare(root, piece["titre"], report, keep=piece)
    files["controle.json"] = last.with_suffix(".json").read_bytes()
    _redo(folder, files, remove=[f"avant/{last.name}", f"avant/{last.stem}.json"])


def _read_json(path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as e:
        raise Failure("illisible", str(e)) from e


def _read(folder):
    try:
        return (folder / "source.musicxml").read_bytes(), _read_json(folder / "morceau.json")
    except OSError as e:
        raise Failure("illisible", str(e)) from e


def _redo(folder, files, remove=()):
    """Remplace des fichiers d'un dossier, et tous ses dessins."""
    with staging(folder) as temporary:
        shutil.copytree(folder, temporary, dirs_exist_ok=True)
        for kind in ("ruban", "passages"):
            shutil.rmtree(temporary / kind, ignore_errors=True)
        for path in remove:
            (temporary / path).unlink()
        write(temporary, files)


def _review(doubts, measure, remaining):
    """Les doutes de la mesure sont corrigés, sauf si son rythme ne tombe toujours pas juste."""
    still = [d for d in remaining if d["mesure"] == measure]
    hands = {d["main"] for d in still}
    reviewed = [d | {"statut": CORRECTED} if d["mesure"] == measure and d["statut"] == TO_CHECK else d
             for d in doubts if d["mesure"] != measure or d["genre"] != "rythme" or d["main"] not in hands]
    return sorted(reviewed + still, key=lambda d: d["mesure"])


def _prepare(root, title, report, keep=None):
    """Tout ce qui se déduit d'une partition : la source, le morceau et les dessins."""
    parsed = musicxml.read(root, title)
    piece = describe(parsed, True)
    if keep:
        # L'utilisateur a pu les changer dans l'app.
        piece |= {key: keep[key] for key in ("titre", "compositeur")}
    source = musicxml.write(root)
    report("lecture", 1, 1)
    return {
        "source.musicxml": source,
        "morceau.json": to_json(piece),
        **_draw(source, len(parsed.measures), report),
    }


def _draw(source, measures, report):
    return draw(source, measures, lambda done, total: report("dessin", done, total))
