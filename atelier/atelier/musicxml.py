"""Lit un MusicXML et en tire les notes, comme `lecteur_musicxml.dart`."""
import io
import xml.etree.ElementTree as ET
import zipfile
from collections import Counter

from atelier.echecs import Echec
from atelier.partition import Mesure, NoteLue, PartitionLue

DEMI_TONS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
EN_NOIRES = {"whole": 4, "half": 2, "quarter": 1, "eighth": 0.5, "16th": 0.25}
ENTETE = ('<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE score-partwise PUBLIC "-//Recordare//DTD MusicXML 4.0 '
          'Partwise//EN" "http://www.musicxml.org/dtds/partwise.dtd">\n')


def ouvrir(octets, extension):
    """La racine de la partition, d'un `.musicxml` ou d'un `.mxl`."""
    try:
        racine = ET.fromstring(_decompresser(octets) if extension == ".mxl" else octets)
    except (ET.ParseError, zipfile.BadZipFile, KeyError, StopIteration, ValueError) as e:
        raise Echec("illisible", str(e)) from e
    if racine.tag != "score-partwise":
        raise Echec("illisible", f"racine {racine.tag}")
    return racine


def _decompresser(octets):
    with zipfile.ZipFile(io.BytesIO(octets)) as archive:
        noms = archive.namelist()
        if "META-INF/container.xml" in noms:
            index = ET.fromstring(archive.read("META-INF/container.xml"))
            chemin = next(e.get("full-path") for e in index.iter() if e.tag.endswith("rootfile"))
        else:
            chemin = next(n for n in noms if "xml" in n and not n.startswith("META-INF"))
        return archive.read(chemin)


def ecrire(racine):
    return ENTETE + ET.tostring(racine, encoding="unicode") + "\n"


def identifier(racine):
    """Donne un `id` unique à chaque note, sans toucher à ceux qui existent.

    La règle est la même dans `lecteur_musicxml.dart`.
    """
    reserves = Counter(n.get("id") for n in racine.iter("note") if n.get("id"))
    donnes = set()
    for p, partie in enumerate(racine.findall("part"), 1):
        for m, mesure in enumerate(partie.findall("measure"), 1):
            for rang, note in enumerate(mesure.findall("note"), 1):
                ident = note.get("id")
                if not ident or ident in donnes:
                    ident = f"t{p}-{m}-{rang}"
                    while ident in reserves or ident in donnes:
                        ident += "x"
                    note.set("id", ident)
                donnes.add(ident)


def lire(racine, titre):
    """`identifier` doit être passé avant."""
    parties = [_Partie(rang) for rang, _ in enumerate(racine.findall("part"))]
    try:
        for lecture, partie in zip(parties, racine.findall("part")):
            lecture.lire(partie)
    except (KeyError, ValueError, TypeError, ZeroDivisionError) as e:
        raise Echec("illisible", repr(e)) from e
    if not parties:
        raise Echec("sansNote")
    compositeur = next((c.text for c in racine.iter("creator") if c.get("type") == "composer"), "")
    return PartitionLue(
        titre=_texte(racine, "work/work-title") or _texte(racine, "movement-title") or titre,
        compositeur=(compositeur or "").strip(),
        tempo=_tempo(racine) or 100,
        mesures=max((p.mesures for p in parties), key=len),
        notes=[n for p in parties for n in p.notes],
        pedales=[x for p in parties for x in p.pedales],
    )


def _texte(element, chemin):
    return (element.findtext(chemin) or "").strip()


def _reel(texte):
    try:
        return float(texte)
    except (TypeError, ValueError):
        return None


def _tempo(racine):
    for e in racine.iter():
        if e.tag == "sound" and (_reel(e.get("tempo")) or 0) > 0:
            return _reel(e.get("tempo"))
        if e.tag == "metronome":
            vitesse, unite = _reel(e.findtext("per-minute")), EN_NOIRES.get(_texte(e, "beat-unit"))
            if vitesse and vitesse > 0 and unite:
                return vitesse * unite * (1.5 if e.find("beat-unit-dot") is not None else 1)
    return None


class _Partie:
    def __init__(self, rang):
        self.rang = rang
        self.notes, self.mesures, self.pedales = [], [], []
        self.divisions, self.temps, self.unite = 1.0, 4, 4
        self.debut_mesure = self.ici = self.loin = self.debut_note = 0.0
        self.pedale = None

    def lire(self, partie):
        actions = {"attributes": self._attributs, "direction": self._direction, "note": self._note,
                   "forward": lambda e: self._avancer(self._duree(e)), "backup": self._reculer}
        for mesure in partie.findall("measure"):
            self.ici = self.loin = self.debut_mesure
            for e in mesure:
                if e.tag in actions:
                    actions[e.tag](e)
            duree = self.loin - self.debut_mesure or self.temps * 4 / self.unite
            self.mesures.append(Mesure(len(self.mesures) + 1, self.debut_mesure, duree, self.temps, self.unite))
            self.debut_mesure += duree
        if self.pedale is not None:
            self.pedales.append((self.pedale, self.debut_mesure))

    def _duree(self, e):
        return float(_texte(e, "duration") or 0) / self.divisions

    def _avancer(self, duree):
        self.ici += duree
        self.loin = max(self.loin, self.ici)

    def _reculer(self, e):
        self.ici = max(self.debut_mesure, self.ici - self._duree(e))

    def _attributs(self, e):
        self.divisions = _reel(e.findtext("divisions")) or self.divisions
        temps, unite = _texte(e, "time/beats"), _texte(e, "time/beat-type")
        if temps and unite:
            self.temps, self.unite = sum(int(t) for t in temps.split("+")), int(unite)

    def _direction(self, e):
        pedale = next(e.iter("pedal"), None)
        if pedale is None:
            return
        heure = max(0.0, self.ici + (_reel(e.findtext("offset")) or 0) / self.divisions)
        if pedale.get("type") in ("stop", "change") and self.pedale is not None:
            self.pedales.append((self.pedale, heure))
            self.pedale = None
        if pedale.get("type") in ("start", "change"):
            self.pedale = heure

    def _note(self, e):
        petite = e.find("grace") is not None
        duree = 0.0 if petite else self._duree(e)
        accord = e.find("chord") is not None
        if not accord:
            self.debut_note = self.ici
        hauteur = e.find("pitch")
        if hauteur is not None and (petite or duree > 0):
            liaisons = {t.get("type") for t in e.findall("tie")}
            droite = self.rang == 0 and (_texte(e, "staff") or "1") == "1"
            self.notes.append(NoteLue(
                id=e.get("id"), midi=_midi(hauteur), main="droite" if droite else "gauche",
                mesure=len(self.mesures) + 1, debut=self.debut_note, duree=duree, petite=petite,
                commence="start" in liaisons, finit="stop" in liaisons))
        if not accord:
            self._avancer(duree)


def _midi(hauteur):
    altere = round(_reel(hauteur.findtext("alter")) or 0)
    return (int(_texte(hauteur, "octave")) + 1) * 12 + DEMI_TONS[_texte(hauteur, "step")] + altere
