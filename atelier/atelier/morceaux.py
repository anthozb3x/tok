"""Les gestes de l'atelier : importer, redessiner, corriger, annuler."""
import json
import shutil
from pathlib import Path

from atelier import midi, musicxml
from atelier.controle import A_VERIFIER, CORRIGEE, VERSION, controler
from atelier.correction import corriger as appliquer
from atelier.dessins import dessiner
from atelier.dossier import chantier, ecrire, en_json
from atelier.echecs import Echec
from atelier.partition import decrire
from atelier.photo import lire_pages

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
        doutes = []
        fichiers = {"source.mid": octets, "morceau.json": en_json(decrire(midi.lire(octets, fichier.stem), False))}
        dire("lecture", 1, 1)
    else:
        racine = musicxml.ouvrir(octets, extension)
        musicxml.identifier(racine)
        doutes = controler(racine)
        fichiers = _preparer(racine, fichier.stem, dire)
    fichiers["controle.json"] = en_json({"version": VERSION, "doutes": doutes})
    with chantier(dossier) as provisoire:
        ecrire(provisoire, fichiers)


def lire_photo(photos, dossier, lecteur, dire):
    photos, dossier = [Path(p) for p in photos], Path(dossier)
    if dossier.exists():
        raise Echec("existeDeja", str(dossier))
    racine, debuts = lire_pages(photos, lecteur, dire)
    musicxml.identifier(racine)
    fichiers = _preparer(racine, "Sans titre", dire)
    fichiers["controle.json"] = en_json({"version": VERSION, "pages": debuts, "doutes": controler(racine, photo=True)})
    for rang, photo in enumerate(photos, 1):
        fichiers[f"photos/{rang:02}{photo.suffix.lower()}"] = photo.read_bytes()
    with chantier(dossier) as provisoire:
        ecrire(provisoire, fichiers)


def redessiner(dossier, dire):
    dossier = Path(dossier)
    source, morceau = _lire(dossier)
    _refaire(dossier, _dessiner(source.decode("utf-8"), len(morceau["mesures"]), dire))


def corriger(dossier, mesure, gestes, dire):
    """Corrige une mesure. L'ancienne version reste dans `avant/`, pour pouvoir annuler."""
    dossier = Path(dossier)
    source, morceau = _lire(dossier)
    racine = musicxml.ouvrir(source, ".musicxml")
    appliquer(racine, mesure, gestes)
    fichiers = _preparer(racine, morceau["titre"], dire, garder=morceau)
    controle = _lire_json(dossier / "controle.json")
    controle["doutes"] = _revoir(controle["doutes"], mesure, controler(racine))
    rang = len(list((dossier / "avant").glob("*.musicxml"))) + 1
    fichiers |= {
        "controle.json": en_json(controle),
        f"avant/{rang:03}.musicxml": source,
        f"avant/{rang:03}.json": (dossier / "controle.json").read_bytes(),
    }
    _refaire(dossier, fichiers)


def annuler(dossier, dire):
    """Revient à la partition d'avant la dernière correction."""
    dossier = Path(dossier)
    _, morceau = _lire(dossier)
    derniere = max((dossier / "avant").glob("*.musicxml"), default=None)
    if derniere is None:
        raise Echec("illisible", "aucune correction à annuler")
    racine = musicxml.ouvrir(derniere.read_bytes(), ".musicxml")
    fichiers = _preparer(racine, morceau["titre"], dire, garder=morceau)
    fichiers["controle.json"] = derniere.with_suffix(".json").read_bytes()
    _refaire(dossier, fichiers, retirer=[f"avant/{derniere.name}", f"avant/{derniere.stem}.json"])


def _lire_json(chemin):
    try:
        return json.loads(chemin.read_text(encoding="utf-8"))
    except (OSError, ValueError) as e:
        raise Echec("illisible", str(e)) from e


def _lire(dossier):
    try:
        return (dossier / "source.musicxml").read_bytes(), _lire_json(dossier / "morceau.json")
    except OSError as e:
        raise Echec("illisible", str(e)) from e


def _refaire(dossier, fichiers, retirer=()):
    """Remplace des fichiers d'un dossier, et tous ses dessins."""
    with chantier(dossier) as provisoire:
        shutil.copytree(dossier, provisoire, dirs_exist_ok=True)
        for genre in ("ruban", "passages"):
            shutil.rmtree(provisoire / genre, ignore_errors=True)
        for chemin in retirer:
            (provisoire / chemin).unlink()
        ecrire(provisoire, fichiers)


def _revoir(doutes, mesure, restants):
    """Les doutes de la mesure sont corrigés, sauf si son rythme ne tombe toujours pas juste."""
    encore = [d for d in restants if d["mesure"] == mesure]
    mains = {d["main"] for d in encore}
    revus = [d | {"statut": CORRIGEE} if d["mesure"] == mesure and d["statut"] == A_VERIFIER else d
             for d in doutes if d["mesure"] != mesure or d["genre"] != "rythme" or d["main"] not in mains]
    return sorted(revus + encore, key=lambda d: d["mesure"])


def _preparer(racine, titre, dire, garder=None):
    """Tout ce qui se déduit d'une partition : la source, le morceau et les dessins."""
    lue = musicxml.lire(racine, titre)
    morceau = decrire(lue, True)
    if garder:
        # L'utilisateur a pu les changer dans l'app.
        morceau |= {cle: garder[cle] for cle in ("titre", "compositeur")}
    source = musicxml.ecrire(racine)
    dire("lecture", 1, 1)
    return {
        "source.musicxml": source,
        "morceau.json": en_json(morceau),
        **_dessiner(source, len(lue.mesures), dire),
    }


def _dessiner(source, mesures, dire):
    return dessiner(source, mesures, lambda fait, total: dire("dessin", fait, total))
