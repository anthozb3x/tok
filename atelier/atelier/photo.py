"""Lit des photos : le module photo reconnaît chaque page, l'atelier les met bout à bout."""
import json
import subprocess
import tempfile
from pathlib import Path
from threading import Thread

from atelier import musicxml
from atelier.echecs import Echec


def lire_pages(images, lecteur, dire):
    """Rend la partition entière et la première mesure de chaque page."""
    with tempfile.TemporaryDirectory() as tmp:
        _reconnaitre(images, lecteur, tmp, dire)
        pages = [Path(tmp) / f"{rang}.musicxml" for rang in range(1, len(images) + 1)]
        racines = [musicxml.ouvrir(p.read_bytes(), ".musicxml") if p.exists() else None for p in pages]
    lues = [r for r in racines if r is not None and next(r.iter("pitch"), None) is not None]
    if not lues:
        raise Echec("photoIllisible")
    debuts, total = [], 1
    for racine in racines:
        debuts.append(total)
        total += len(racine.find("part").findall("measure")) if racine in lues else 0
    return assembler(lues), debuts


def _reconnaitre(images, lecteur, vers, dire):
    try:
        processus = subprocess.Popen([*lecteur, "--vers", vers, *map(str, images)], stdout=subprocess.PIPE,
                                     stderr=subprocess.PIPE, encoding="utf-8", errors="replace")
    except OSError as e:
        raise Echec("modulePhotoAbsent", str(e)) from e
    # homr remplit vite son canal d'erreurs : il faut le vider pendant qu'il travaille.
    bavardage = []
    with processus:
        fil = Thread(target=lambda: bavardage.extend(processus.stderr), daemon=True)
        fil.start()
        try:
            for ligne in processus.stdout:
                etape = json.loads(ligne)
                dire(etape["etape"], etape["fait"], etape["total"])
            fil.join()
        except BaseException:
            processus.kill()
            raise
    if processus.returncode:
        raise Echec("photoIllisible", "".join(bavardage[-20:]))


def assembler(racines):
    """Les mesures de toutes les pages dans une seule partition, numérotées à la suite."""
    premiere, *suite = racines
    parties = premiere.findall("part")
    for racine in suite:
        for partie, autre in zip(parties, racine.findall("part")):
            _prolonger(partie, autre)
    for partie in parties:
        for numero, mesure in enumerate(partie.findall("measure"), 1):
            mesure.set("number", str(numero))
    # Le module devine parfois un titre dans les annotations : l'utilisateur écrira le sien.
    for nom in ("work", "movement-title"):
        for e in premiere.findall(nom):
            premiere.remove(e)
    return premiere


def _prolonger(partie, suite):
    """Une page commence par rappeler clés, armure et chiffrage : on ne garde que ce qui change."""
    acquis = {}
    for a in (a for m in partie.findall("measure") for a in m.findall("attributes")):
        acquis |= {_cle(e): _texte(e) for e in a}
    mesures = suite.findall("measure")
    for a in mesures[0].findall("attributes") if mesures else ():
        for e in list(a):
            if acquis.get(_cle(e)) == _texte(e):
                a.remove(e)
        if not len(a):
            mesures[0].remove(a)
    partie.extend(mesures)


def _cle(e):
    return e.tag, e.get("number")


def _texte(e):
    return [(x.tag, (x.text or "").strip()) for x in e.iter()]
