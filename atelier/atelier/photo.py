"""Lit des photos : le module photo reconnaît chaque page, l'atelier les met bout à bout."""
import json
import subprocess
import tempfile
from pathlib import Path
from threading import Thread

from atelier import musicxml
from atelier.failures import Failure


def read_pages(images, reader, report):
    """Rend la partition entière et la première mesure de chaque page."""
    with tempfile.TemporaryDirectory() as tmp:
        _recognize(images, reader, tmp, report)
        pages = [Path(tmp) / f"{rank}.musicxml" for rank in range(1, len(images) + 1)]
        roots = [musicxml.open_score(p.read_bytes(), ".musicxml") if p.exists() else None for p in pages]
    read = [r for r in roots if r is not None and next(r.iter("pitch"), None) is not None]
    if not read:
        raise Failure("photoIllisible")
    starts, total = [], 1
    for root in roots:
        starts.append(total)
        total += len(root.find("part").findall("measure")) if root in read else 0
    return assemble(read), starts


def _recognize(images, reader, target, report):
    try:
        process = subprocess.Popen([*reader, "--vers", target, *map(str, images)], stdout=subprocess.PIPE,
                                     stderr=subprocess.PIPE, encoding="utf-8", errors="replace")
    except OSError as e:
        raise Failure("modulePhotoAbsent", str(e)) from e
    # homr remplit vite son canal d'erreurs : il faut le vider pendant qu'il travaille.
    chatter = []
    with process:
        thread = Thread(target=lambda: chatter.extend(process.stderr), daemon=True)
        thread.start()
        try:
            for line in process.stdout:
                stage = json.loads(line)
                report(stage["etape"], stage["fait"], stage["total"])
            thread.join()
        except BaseException:
            process.kill()
            raise
    if process.returncode:
        raise Failure("photoIllisible", "".join(chatter[-20:]))


def assemble(roots):
    """Les mesures de toutes les pages dans une seule partition, numérotées à la suite."""
    first, *events = roots
    parts = first.findall("part")
    for root in events:
        for part, other in zip(parts, root.findall("part")):
            _extend(part, other)
    for part in parts:
        for number, measure in enumerate(part.findall("measure"), 1):
            measure.set("number", str(number))
    # Le module devine parfois un titre dans les annotations : l'utilisateur écrira le sien.
    for name in ("work", "movement-title"):
        for e in first.findall(name):
            first.remove(e)
    return first


def _extend(part, events):
    """Une page commence par rappeler clés, armure et chiffrage : on ne garde que ce qui change."""
    earned = {}
    for a in (a for m in part.findall("measure") for a in m.findall("attributes")):
        earned |= {_key(e): _text(e) for e in a}
    measures = events.findall("measure")
    for a in measures[0].findall("attributes") if measures else ():
        for e in list(a):
            if earned.get(_key(e)) == _text(e):
                a.remove(e)
        if not len(a):
            measures[0].remove(a)
    part.extend(measures)


def _key(e):
    return e.tag, e.get("number")


def _text(e):
    return [(x.tag, (x.text or "").strip()) for x in e.iter()]
