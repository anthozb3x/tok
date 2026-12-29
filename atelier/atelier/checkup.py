"""Repère les mesures douteuses. Il signale, il ne corrige jamais tout seul."""
from collections import defaultdict
from xml.etree.ElementTree import SubElement

from atelier.musicxml import SEMITONES
from atelier.sheet import NO_GAP

VERSION = 1
TO_CHECK, CONFIRMED, CORRECTED = "a_verifier", "validee", "corrigee"
SHARPS_ORDER = "FCGDAEB"


def review(root, photo=False):
    """La liste des doutes, dans l'ordre du morceau."""
    doubts = [d for rank, part in enumerate(root.findall("part")) for d in _rhythm(rank, part)]
    if photo:
        doubts += [d for rank, part in enumerate(root.findall("part")) for d in _accidentals(rank, part)]
    return sorted(doubts, key=lambda d: d["mesure"])


def _hand(rank, note):
    return "droite" if rank == 0 and (note.findtext("staff") or "1").strip() == "1" else "gauche"


def _rhythm(rank, part):
    """Une voix qui ne remplit pas sa mesure, ou qui en déborde."""
    read, divisions, expected = [], 1.0, 4.0
    for number, measure in enumerate(part.findall("measure"), 1):
        for a in measure.findall("attributes"):
            divisions = float(a.findtext("divisions") or divisions)
            if a.findtext("time/beats") and a.findtext("time/beat-type"):
                beats = sum(int(t) for t in a.findtext("time/beats").split("+"))
                expected = beats * 4 / int(a.findtext("time/beat-type"))
        read.append((number, measure.get("implicit") == "yes", expected, _durations(rank, measure, divisions)))
    pickup = _pickup(read)
    doubts = []
    for number, implicit, expected, hands in read:
        for hand, voice in sorted(hands.items()):
            found = _wrong_duration(list(voice.values()), expected)
            if found is None or implicit or (number in pickup and found < expected):
                continue
            doubts.append({"genre": "rythme", "mesure": number, "main": hand, "statut": TO_CHECK,
                           "trouve": found, "attendu": expected})
    return doubts


def _durations(rank, measure, divisions):
    """`{main: {voix: heure de fin}}`, en noires depuis le début de la mesure."""
    hands, here = defaultdict(dict), 0.0
    for e in measure:
        duration = float(e.findtext("duration") or 0) / divisions
        if e.tag == "backup":
            here = max(0.0, here - duration)
        elif e.tag == "forward":
            here += duration
        elif e.tag == "note" and e.find("grace") is None and e.find("chord") is None:
            here += duration
            voice = hands[_hand(rank, e)]
            key = e.findtext("voice") or "1"
            voice[key] = max(voice.get(key, 0.0), here)
    return hands


def _wrong_duration(voice, expected):
    """La première voix doit remplir la mesure. Une voix en plus peut s'arrêter avant, pas déborder."""
    if abs(voice[0] - expected) > NO_GAP:
        return voice[0]
    return next((v for v in voice[1:] if v > expected + NO_GAP), None)


def _pickup(read):
    """Le début et la fin d'un morceau peuvent se partager une mesure."""
    def length(parsed):
        return max((v for voice in parsed[3].values() for v in voice.values()), default=parsed[2])

    if len(read) < 2:
        return set()
    first, last = read[0], read[-1]
    if length(first) >= first[2] - NO_GAP:
        return set()
    if abs(length(first) + length(last) - last[2]) < NO_GAP:
        return {first[0], last[0]}
    # Une levée sans fin complémentaire reste une levée.
    return {first[0]} if length(last) >= last[2] - NO_GAP else set()


def _accidentals(rank, part):
    """Une altération hors de la tonalité, et seule dans tout le morceau."""
    seen, key_signature = defaultdict(list), {}
    for number, measure in enumerate(part.findall("measure"), 1):
        for e in measure:
            if e.tag == "attributes" and e.findtext("key/fifths"):
                key_signature = _key_signature(int(e.findtext("key/fifths")))
            if e.tag == "note" and e.find("pitch") is not None:
                steps, altered = e.findtext("pitch/step"), round(float(e.findtext("pitch/alter") or 0))
                if altered != key_signature.get(steps, 0):
                    seen[steps, altered].append((number, e))
    return [{"genre": "alteration", "mesure": number, "main": _hand(rank, e), "statut": TO_CHECK, "note": e.get("id")}
            for alone in seen.values() if len(alone) == 1 for number, e in alone]


def _key_signature(fifths):
    steps = SHARPS_ORDER[:fifths] if fifths >= 0 else SHARPS_ORDER[fifths:]
    return dict.fromkeys(steps, 1 if fifths >= 0 else -1)


def write_pitch(note, midi, fifths):
    """Écrit la hauteur avec des dièses ou des bémols, selon l'armure."""
    key_signature = _key_signature(fifths)
    signs = (0, 1, -1) if fifths >= 0 else (0, -1, 1)
    choice = [(steps, a) for a in signs for steps, tone in SEMITONES.items() if (tone + a) % 12 == midi % 12]
    steps, altered = next(((p, a) for p, a in choice if key_signature.get(p, 0) == a), choice[0])
    pitch = note.find("pitch")
    pitch.clear()
    SubElement(pitch, "step").text = steps
    if altered:
        SubElement(pitch, "alter").text = str(altered)
    SubElement(pitch, "octave").text = str((midi - altered) // 12 - 1)
