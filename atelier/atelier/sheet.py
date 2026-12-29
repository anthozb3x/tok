"""Les règles de la partition, les mêmes que `assemblage.dart` : liaisons, petites notes et pédale."""
from collections import Counter
from dataclasses import dataclass, field, replace

from atelier.failures import Failure

VERSION = 1
GRACE_NOTE = 0.125
NO_GAP = 0.001


@dataclass(frozen=True)
class Measure:
    number: int
    start: float
    duration: float
    beats: int = 4
    unit: int = 4


@dataclass(frozen=True)
class ParsedNote:
    id: str
    midi: int
    hand: str
    measure: int
    start: float
    duration: float
    grace: bool = False
    starts: bool = False
    ends: bool = False
    tied: tuple = ()

    @property
    def end(self):
        return self.start + self.duration


@dataclass(frozen=True)
class ParsedSheet:
    title: str
    composer: str
    tempo: float
    measures: list
    notes: list
    pedals: list = field(default_factory=list)


def describe(parsed, drawings):
    """Le contenu de `morceau.json`."""
    if not parsed.notes:
        raise Failure("sansNote")
    notes = sorted(_tie(_place_grace_notes(parsed.notes)), key=lambda n: (n.start, n.midi))
    return {
        "version": VERSION,
        "titre": parsed.title,
        "compositeur": parsed.composer,
        "tempo": parsed.tempo,
        "dessins": drawings,
        "mesures": [_describe_measure(m) for m in parsed.measures],
        "notes": [_describe_note(n, parsed.pedals) for n in notes],
    }


def _describe_measure(m):
    return {"numero": m.number, "debut": m.start, "duree": m.duration, "temps": m.beats, "unite": m.unit}


def _describe_note(n, pedals):
    note = {"id": n.id, "midi": n.midi, "main": n.hand, "mesure": n.measure, "debut": n.start, "duree": n.duration}
    pedal = next((p for p in pedals if p[0] <= n.end < p[1] and n.start < p[1]), None)
    if pedal:
        note["resonance"] = pedal[1] - n.start
    if n.grace:
        note["petite"] = True
    if n.tied:
        note["liees"] = list(n.tied)
    return note


def _place_grace_notes(notes):
    remaining = Counter((n.hand, n.start) for n in notes if n.grace)
    placed = []
    for n in notes:
        if n.grace:
            rank = remaining[(n.hand, n.start)]
            remaining[(n.hand, n.start)] -= 1
            n = replace(n, start=max(0.0, n.start - rank * GRACE_NOTE), duration=GRACE_NOTE)
        placed.append(n)
    return placed


def _tie(notes):
    ringing, finished = {}, []
    for n in sorted(notes, key=lambda n: n.start):
        key = (n.hand, n.midi)
        before = ringing.get(key) if n.ends else None
        starts = n.starts
        if before and abs(before.end - n.start) < NO_GAP:
            del ringing[key]
            n = replace(before, duration=before.duration + n.duration, tied=(*before.tied, n.id))
        if starts:
            if key in ringing:
                finished.append(ringing[key])
            ringing[key] = n
        else:
            finished.append(n)
    return finished + list(ringing.values())
