"""Applique des corrections à une mesure, sans toucher aux `id` des autres notes."""
import copy
import xml.etree.ElementTree as ET
from fractions import Fraction

from atelier.checkup import write_pitch
from atelier.failures import Failure

FIGURES = {4: ("whole", 0), 3: ("half", 1), 2: ("half", 0), 1.5: ("quarter", 1), 1: ("quarter", 0),
           0.75: ("eighth", 1), 0.5: ("eighth", 0), 0.375: ("16th", 1), 0.25: ("16th", 0)}
# Ce qui décrivait l'ancienne note et serait faux sur la nouvelle.
STALE = ("tie", "accidental", "stem", "beam", "notations", "notehead", "time-modification", "lyric")
AFTER_TYPE = ("staff", "notehead", "stem", "accidental", "time-modification", "beam", "notations", "lyric")


def correct(root, number, gestures):
    """`gestes` : `changer`, `silence`, `supprimer` ou `ajouter`, avec l'`id` de la note visée."""
    for part in root.findall("part"):
        measures = part.findall("measure")
        if not 1 <= number <= len(measures):
            raise Failure("illisible", f"mesure {number} absente")
        measure = measures[number - 1]
        own = {n.get("id") for n in measure.iter("note")}
        added = {g["id"] for g in gestures if g["geste"] == "ajouter"}
        here = [g for g in gestures if (g.get("apres") if g["geste"] == "ajouter" else g["id"]) in own | added]
        if here:
            _Measure(part, measure, *_context(measures[:number])).apply(here)


def _context(measures):
    divisions, fifths = 1.0, 0
    for a in (a for m in measures for a in m.findall("attributes")):
        divisions = float(a.findtext("divisions") or divisions)
        fifths = int(a.findtext("key/fifths") or fifths)
    return divisions, fifths


class _Measure:
    def __init__(self, part, measure, divisions, fifths):
        self.part, self.measure, self.divisions, self.fifths = part, measure, divisions, fifths

    def apply(self, gestures):
        for g in gestures:
            if g.get("duree"):
                self._refine(g["duree"])
        returns = self._returns()
        actions = {"changer": self._change, "silence": self._rest, "supprimer": self._delete, "ajouter": self._add}
        for g in gestures:
            note = next((n for n in self.measure.findall("note") if n.get("id") == (g.get("apres") or g["id"])), None)
            if note is None:
                raise Failure("illisible", f"note {g['id']} absente")
            actions[g["geste"]](note, g)
        self._realign(returns)

    def _refine(self, duration):
        """Une durée doit tomber juste : on compte plus finement dans toute la partie s'il le faut."""
        factor = Fraction(duration * self.divisions).limit_denominator(16).denominator
        if factor == 1:
            return
        for e in self.part.iter():
            if e.tag in ("divisions", "duration", "offset") and e.text:
                e.text = _whole(float(e.text) * factor)
        self.divisions *= factor

    def _returns(self):
        """Où chaque `backup` ramène, en divisions depuis le début de la mesure."""
        here, returns = 0.0, []
        for e in self.measure:
            here += _step_of(e)
            if e.tag == "backup":
                here = max(0.0, here - float(e.findtext("duration") or 0))
                returns.append((e, here))
        return returns

    def _realign(self, returns):
        """Après un changement de durée, chaque `backup` revient au même endroit qu'avant."""
        targets, here = dict(returns), 0.0
        for e in list(self.measure):
            here += _step_of(e)
            if e in targets:
                gap = here - targets[e]
                e.tag = "backup" if gap >= 0 else "forward"
                e.find("duration").text = _whole(abs(gap))
                here = targets[e]
                if not gap:
                    self.measure.remove(e)

    def _chord(self, note):
        """La note et celles jouées avec elle, la première d'abord."""
        notes = list(self.measure)
        i = notes.index(note)
        while notes[i].find("chord") is not None:
            i -= 1
        group = [notes[i]]
        for e in notes[i + 1:]:
            if e.tag != "note" or e.find("chord") is None:
                break
            group.append(e)
        return group

    def _change(self, note, g):
        if "midi" in g:
            rest = note.find("rest")
            if rest is not None:
                rest.tag = "pitch"
            write_pitch(note, g["midi"], self.fifths)
        for n in self._chord(note) if g.get("duree") else ():
            self._set_duration(n, g["duree"])
        _clean(note)

    def _set_duration(self, note, duration):
        if duration not in FIGURES:
            raise Failure("illisible", f"durée {duration}")
        figure, points = FIGURES[duration]
        note.find("duration").text = _whole(duration * self.divisions)
        _clean(note)
        for e in note.findall("type") + note.findall("dot"):
            note.remove(e)
        rank = next((i for i, e in enumerate(note) if e.tag in AFTER_TYPE), len(note))
        for i, e in enumerate([ET.Element("type"), *(ET.Element("dot") for _ in range(points))]):
            note.insert(rank + i, e)
        note.find("type").text = figure

    def _rest(self, note, _):
        group = self._chord(note)
        if len(group) > 1:
            return self._delete(note, _)
        pitch = note.find("pitch")
        if pitch is not None:
            pitch.clear()
            pitch.tag = "rest"
        return _clean(note)

    def _delete(self, note, _):
        group = self._chord(note)
        if group[0] is note and len(group) > 1:
            # L'accord garde sa place : la note suivante en devient la première.
            group[1].remove(group[1].find("chord"))
        self.measure.remove(note)

    def _add(self, neighbor, g):
        fresh = copy.deepcopy(neighbor)
        fresh.set("id", g["id"])
        for e in fresh.findall("chord") + fresh.findall("grace"):
            fresh.remove(e)
        last = self._chord(neighbor)[-1]
        self.measure.insert(list(self.measure).index(last) + 1, fresh)
        self._change(fresh, g)


def _clean(note):
    for e in [e for e in note if e.tag in STALE]:
        note.remove(e)


def _step_of(e):
    if e.tag == "forward" or (e.tag == "note" and e.find("chord") is None and e.find("grace") is None):
        return float(e.findtext("duration") or 0)
    return 0.0


def _whole(x):
    return str(round(x)) if abs(x - round(x)) < 1e-6 else str(x)
