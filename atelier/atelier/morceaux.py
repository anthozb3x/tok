"""Les deux gestes de l'atelier : importer un fichier, redessiner un dossier."""
import json
import shutil
from pathlib import Path

from atelier import midi, musicxml
from atelier.dessins import dessiner
from atelier.dossier import chantier, ecrire, en_json
from atelier.echecs import Echec
from atelier.partition import decrire

PARTITIONS = {".musicxml", ".xml", ".mxl"}
MIDI = {".mid", ".midi"}


def importer(fichier, dossier, dire, remplacer=False):
    fichier, dossier = Path(fichier), Path(dossier)
    if dossier.exists() and not remplacer:
        raise Echec("existeDeja", str(dossier))
    extension = fichier.suffix.lower()
    if extension not in PARTITIONS | MIDI:
        raise Echec("formatInconnu", extension)
    try:
        octets = fichier.read_bytes()
    except OSError as e:
        raise Echec("illisible", str(e)) from e
    if not octets:
        raise Echec("vide")

    dire("lecture", 0, 1)
    if extension in MIDI:
        fichiers = {"source.mid": octets, "morceau.json": en_json(decrire(midi.lire(octets, fichier.stem), False))}
        dire("lecture", 1, 1)
    else:
        racine = musicxml.ouvrir(octets, extension)
        musicxml.identifier(racine)
        fichiers = _preparer(racine, fichier.stem, dire)
    fichiers["controle.json"] = en_json({"version": 1, "doutes": []})
    with chantier(dossier) as provisoire:
        ecrire(provisoire, fichiers)


def redessiner(dossier, dire):
    dossier = Path(dossier)
    try:
        source = (dossier / "source.musicxml").read_bytes()
        mesures = len(json.loads((dossier / "morceau.json").read_text(encoding="utf-8"))["mesures"])
    except (OSError, ValueError, KeyError) as e:
        raise Echec("illisible", str(e)) from e
    dessins = _dessiner(source.decode("utf-8"), mesures, dire)
    with chantier(dossier) as provisoire:
        shutil.copytree(dossier, provisoire, dirs_exist_ok=True)
        for genre in ("ruban", "passages"):
            shutil.rmtree(provisoire / genre, ignore_errors=True)
        ecrire(provisoire, dessins)


def _preparer(racine, titre, dire):
    """Tout ce qui se déduit d'une partition : la source, le morceau et les dessins."""
    lue = musicxml.lire(racine, titre)
    morceau = decrire(lue, True)
    source = musicxml.ecrire(racine)
    dire("lecture", 1, 1)
    return {
        "source.musicxml": source,
        "morceau.json": en_json(morceau),
        **_dessiner(source, len(lue.mesures), dire),
    }


def _dessiner(source, mesures, dire):
    return dessiner(source, mesures, lambda fait, total: dire("dessin", fait, total))
