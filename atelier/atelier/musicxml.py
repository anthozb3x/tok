"""Lit un MusicXML et en tire les notes, comme `lecteur_musicxml.dart`."""
import io
import xml.etree.ElementTree as ET
import zipfile
from collections import Counter

from atelier.failures import Failure
from atelier.sheet import Measure, ParsedNote, ParsedSheet

SEMITONES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
IN_QUARTERS = {"whole": 4, "half": 2, "quarter": 1, "eighth": 0.5, "16th": 0.25}
HEADER = ('<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE score-partwise PUBLIC "-//Recordare//DTD MusicXML 4.0 '
          'Partwise//EN" "http://www.musicxml.org/dtds/partwise.dtd">\n')


def open_score(octets, extension):
    """La racine de la partition, d'un `.musicxml` ou d'un `.mxl`."""
    try:
        root = ET.fromstring(_decompress(octets) if extension == ".mxl" else octets)
    except (ET.ParseError, zipfile.BadZipFile, KeyError, StopIteration, ValueError) as e:
        raise Failure("illisible", str(e)) from e
    if root.tag != "score-partwise":
        raise Failure("illisible", f"racine {root.tag}")
    return root


def _decompress(octets):
    with zipfile.ZipFile(io.BytesIO(octets)) as archive:
        names = archive.namelist()
        if "META-INF/container.xml" in names:
            index = ET.fromstring(archive.read("META-INF/container.xml"))
            path = next(e.get("full-path") for e in index.iter() if e.tag.endswith("rootfile"))
        else:
            path = next(n for n in names if "xml" in n and not n.startswith("META-INF"))
        return archive.read(path)


def write(root):
    return HEADER + ET.tostring(root, encoding="unicode") + "\n"


def identifier(root):
    """Donne un `id` unique à chaque note, sans toucher à ceux qui existent.

    La règle est la même dans `lecteur_musicxml.dart`.
    """
    reserves = Counter(n.get("id") for n in root.iter("note") if n.get("id"))
    given = set()
    for p, part in enumerate(root.findall("part"), 1):
        for m, measure in enumerate(part.findall("measure"), 1):
            for rank, note in enumerate(measure.findall("note"), 1):
                ident = note.get("id")
                if not ident or ident in given:
                    ident = f"t{p}-{m}-{rank}"
                    while ident in reserves or ident in given:
                        ident += "x"
                    note.set("id", ident)
                given.add(ident)


def read(root, title):
    """`identifier` doit être passé avant."""
    parts = [_Part(rank) for rank, _ in enumerate(root.findall("part"))]
    try:
        for reading, part in zip(parts, root.findall("part")):
            reading.read(part)
    except (KeyError, ValueError, TypeError, ZeroDivisionError) as e:
        raise Failure("illisible", repr(e)) from e
    if not parts:
        raise Failure("sansNote")
    composer = next((c.text for c in root.iter("creator") if c.get("type") == "composer"), "")
    return ParsedSheet(
        title=_text(root, "work/work-title") or _text(root, "movement-title") or title,
        composer=(composer or "").strip(),
        tempo=_tempo(root) or 100,
        measures=max((p.measures for p in parts), key=len),
        notes=[n for p in parts for n in p.notes],
        pedals=[x for p in parts for x in p.pedals],
    )


def _text(element, path):
    return (element.findtext(path) or "").strip()


def _real(text):
    try:
        return float(text)
    except (TypeError, ValueError):
        return None


def _tempo(root):
    for e in root.iter():
        if e.tag == "sound" and (_real(e.get("tempo")) or 0) > 0:
            return _real(e.get("tempo"))
        if e.tag == "metronome":
            speed, unit = _real(e.findtext("per-minute")), IN_QUARTERS.get(_text(e, "beat-unit"))
            if speed and speed > 0 and unit:
                return speed * unit * (1.5 if e.find("beat-unit-dot") is not None else 1)
    return None


class _Part:
    def __init__(self, rank):
        self.rank = rank
        self.notes, self.measures, self.pedals = [], [], []
        self.divisions, self.beats, self.unit = 1.0, 4, 4
        self.measure_start = self.here = self.far = self.note_start = 0.0
        self.pedal = None

    def read(self, part):
        actions = {"attributes": self._attributes, "direction": self._direction, "note": self._note,
                   "forward": lambda e: self._advance(self._duration(e)), "backup": self._step_back}
        for measure in part.findall("measure"):
            self.here = self.far = self.measure_start
            for e in measure:
                if e.tag in actions:
                    actions[e.tag](e)
            duration = self.far - self.measure_start or self.beats * 4 / self.unit
            self.measures.append(Measure(len(self.measures) + 1, self.measure_start, duration, self.beats, self.unit))
            self.measure_start += duration
        if self.pedal is not None:
            self.pedals.append((self.pedal, self.measure_start))

    def _duration(self, e):
        return float(_text(e, "duration") or 0) / self.divisions

    def _advance(self, duration):
        self.here += duration
        self.far = max(self.far, self.here)

    def _step_back(self, e):
        self.here = max(self.measure_start, self.here - self._duration(e))

    def _attributes(self, e):
        self.divisions = _real(e.findtext("divisions")) or self.divisions
        beats, unit = _text(e, "time/beats"), _text(e, "time/beat-type")
        if beats and unit:
            self.beats, self.unit = sum(int(t) for t in beats.split("+")), int(unit)

    def _direction(self, e):
        pedal = next(e.iter("pedal"), None)
        if pedal is None:
            return
        time = max(0.0, self.here + (_real(e.findtext("offset")) or 0) / self.divisions)
        if pedal.get("type") in ("stop", "change") and self.pedal is not None:
            self.pedals.append((self.pedal, time))
            self.pedal = None
        if pedal.get("type") in ("start", "change"):
            self.pedal = time

    def _note(self, e):
        grace = e.find("grace") is not None
        duration = 0.0 if grace else self._duration(e)
        chord = e.find("chord") is not None
        if not chord:
            self.note_start = self.here
        pitch = e.find("pitch")
        if pitch is not None and (grace or duration > 0):
            ties = {t.get("type") for t in e.findall("tie")}
            right = self.rank == 0 and (_text(e, "staff") or "1") == "1"
            self.notes.append(ParsedNote(
                id=e.get("id"), midi=_midi(pitch), hand="droite" if right else "gauche",
                measure=len(self.measures) + 1, start=self.note_start, duration=duration, grace=grace,
                starts="start" in ties, ends="stop" in ties))
        if not chord:
            self._advance(duration)


def _midi(pitch):
    altered = round(_real(pitch.findtext("alter")) or 0)
    return (int(_text(pitch, "octave")) + 1) * 12 + SEMITONES[_text(pitch, "step")] + altered
