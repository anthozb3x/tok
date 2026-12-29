"""Lit un fichier MIDI, comme `lecteur_midi.dart`."""
from math import floor

from atelier.failures import Failure
from atelier.sheet import NO_GAP, Measure, ParsedNote, ParsedSheet

GRID = 24
DRUMS = 9
MIDDLE_C = 60


def read(octets, title):
    try:
        steps, tracks = _tracks(octets)
    except (IndexError, ValueError) as e:
        raise Failure("illisible", str(e)) from e

    def beat(tick):
        # L'arrondi de Python va au pair le plus proche, pas celui de Dart.
        return floor(tick / steps * GRID + 0.5) / GRID

    events = sorted((e for p in tracks for e in p), key=lambda e: e[0])
    notes = _separate([n for n in (_notes(p, beat) for p in tracks) if n])
    end = max((n[2] for _, n in notes), default=0.0)
    measures = _measures([e for e in events if e[1] == "chiffrage"], beat, end)
    tempo = next((e[2] for e in events if e[1] == "tempo" and e[2]), None)
    name = next((e[2] for e in (tracks[0] if tracks else []) if e[1] == "titre"), "")
    return ParsedSheet(
        title=name or title, composer="", tempo=60e6 / tempo if tempo else 120, measures=measures,
        notes=[ParsedNote(f"n{i}", midi, hand, max(m.number for m in measures if m.start <= start), start, end_ - start)
               for i, (hand, (midi, start, end_)) in enumerate(notes, 1)],
        pedals=_pedals([e for e in events if e[1] == "pedale"], beat, end))


def _tracks(octets):
    if octets[:4] != b"MThd":
        raise ValueError("en-tête MIDI absent")
    division = int.from_bytes(octets[12:14], "big")
    if not division or division & 0x8000:
        raise ValueError("temps en images par seconde")
    i, tracks = 8 + int.from_bytes(octets[4:8], "big"), []
    while i + 8 <= len(octets):
        size = int.from_bytes(octets[i + 4:i + 8], "big")
        block = octets[i + 8:i + 8 + size]
        if len(block) < size:
            raise ValueError("fichier MIDI coupé")
        if octets[i:i + 4] == b"MTrk":
            tracks.append(_events(block))
        i += 8 + size
    return division, tracks


def _variable(o, i):
    value = 0
    while True:
        value = value << 7 | o[i] & 0x7F
        i += 1
        if o[i - 1] < 0x80:
            return value, i


def _events(o):
    events, i, tick, status = [], 0, 0, 0
    while i < len(o):
        waiting, i = _variable(o, i)
        tick += waiting
        if o[i] >= 0x80:
            status, i = o[i], i + 1
        if status >= 0xF0:
            kind = o[i] if status == 0xFF else None
            size, i = _variable(o, i + (status == 0xFF))
            if kind == 0x2F:
                break
            meta = _meta(tick, kind, o[i:i + size])
            events += [meta] if meta else []
            i += size
        elif status >= 0x80:
            command, a = status & 0xF0, o[i]
            b = 0 if command in (0xC0, 0xD0) else o[i + 1]
            i += 1 if command in (0xC0, 0xD0) else 2
            if status & 0x0F == DRUMS:
                continue
            if command in (0x80, 0x90):
                events.append((tick, "note", a, command == 0x90 and b > 0))
            elif command == 0xB0 and a == 64:
                events.append((tick, "pedale", b >= 64))
        else:
            raise ValueError("événement MIDI sans statut")
    return events


def _meta(tick, kind, data):
    if kind == 0x03:
        return tick, "titre", data.decode("latin-1").strip()
    if kind == 0x51 and len(data) == 3:
        return tick, "tempo", int.from_bytes(data, "big")
    if kind == 0x58 and len(data) >= 2:
        return tick, "chiffrage", data[0], 1 << data[1]
    return None


def _notes(track, beat):
    ringing, notes = {}, []

    def close(midi, time):
        if midi in ringing:
            start = ringing.pop(midi)
            notes.append((midi, start, max(time, start + 1 / GRID)))

    for e in track:
        if e[1] == "note":
            close(e[2], beat(e[0]))
            if e[3]:
                ringing[e[2]] = beat(e[0])
    for midi in list(ringing):
        close(midi, beat(track[-1][0]))
    return notes


def _separate(tracks):
    high = max(tracks, key=lambda p: sum(n[0] for n in p) / len(p), default=None)

    def hand(track, note):
        right = note[0] >= MIDDLE_C if len(tracks) == 1 else track is high
        return "droite" if right else "gauche"

    return sorted(((hand(p, n), n) for p in tracks for n in p), key=lambda x: (x[1][1], x[1][0]))


def _measures(time_signatures, beat, end):
    measures, start, beats, unit = [], 0.0, 4, 4
    while start < end or not measures:
        while time_signatures and beat(time_signatures[0][0]) <= start + NO_GAP:
            _, _, t, u = time_signatures.pop(0)
            beats, unit = (t, u) if t else (beats, unit)
        measures.append(Measure(len(measures) + 1, start, beats * 4 / unit, beats, unit))
        start += beats * 4 / unit
    return measures


def _pedals(events, beat, end):
    pedals, start = [], None
    for tick, _, pressed in events:
        if pressed and start is None:
            start = beat(tick)
        elif not pressed and start is not None:
            pedals.append((start, beat(tick)))
            start = None
    return pedals if start is None else [*pedals, (start, end)]
