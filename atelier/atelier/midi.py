"""Lit un fichier MIDI, comme `lecteur_midi.dart`."""
from math import floor

from atelier.echecs import Echec
from atelier.partition import ECART_NUL, Mesure, NoteLue, PartitionLue

GRILLE = 24
BATTERIE = 9
DO_CENTRAL = 60


def lire(octets, titre):
    try:
        pas, pistes = _pistes(octets)
    except (IndexError, ValueError) as e:
        raise Echec("illisible", str(e)) from e

    def beat(tick):
        # L'arrondi de Python va au pair le plus proche, pas celui de Dart.
        return floor(tick / pas * GRILLE + 0.5) / GRILLE

    tous = sorted((e for p in pistes for e in p), key=lambda e: e[0])
    notes = _separer([n for n in (_notes(p, beat) for p in pistes) if n])
    fin = max((n[2] for _, n in notes), default=0.0)
    mesures = _mesures([e for e in tous if e[1] == "chiffrage"], beat, fin)
    tempo = next((e[2] for e in tous if e[1] == "tempo" and e[2]), None)
    nom = next((e[2] for e in (pistes[0] if pistes else []) if e[1] == "titre"), "")
    return PartitionLue(
        titre=nom or titre, compositeur="", tempo=60e6 / tempo if tempo else 120, mesures=mesures,
        notes=[NoteLue(f"n{i}", midi, main, max(m.numero for m in mesures if m.debut <= debut), debut, fin_ - debut)
               for i, (main, (midi, debut, fin_)) in enumerate(notes, 1)],
        pedales=_pedales([e for e in tous if e[1] == "pedale"], beat, fin))


def _pistes(octets):
    if octets[:4] != b"MThd":
        raise ValueError("en-tête MIDI absent")
    division = int.from_bytes(octets[12:14], "big")
    if not division or division & 0x8000:
        raise ValueError("temps en images par seconde")
    i, pistes = 8 + int.from_bytes(octets[4:8], "big"), []
    while i + 8 <= len(octets):
        taille = int.from_bytes(octets[i + 4:i + 8], "big")
        bloc = octets[i + 8:i + 8 + taille]
        if len(bloc) < taille:
            raise ValueError("fichier MIDI coupé")
        if octets[i:i + 4] == b"MTrk":
            pistes.append(_evenements(bloc))
        i += 8 + taille
    return division, pistes


def _variable(o, i):
    valeur = 0
    while True:
        valeur = valeur << 7 | o[i] & 0x7F
        i += 1
        if o[i - 1] < 0x80:
            return valeur, i


def _evenements(o):
    suite, i, tick, statut = [], 0, 0, 0
    while i < len(o):
        attente, i = _variable(o, i)
        tick += attente
        if o[i] >= 0x80:
            statut, i = o[i], i + 1
        if statut >= 0xF0:
            genre = o[i] if statut == 0xFF else None
            taille, i = _variable(o, i + (statut == 0xFF))
            if genre == 0x2F:
                break
            meta = _meta(tick, genre, o[i:i + taille])
            suite += [meta] if meta else []
            i += taille
        elif statut >= 0x80:
            commande, a = statut & 0xF0, o[i]
            b = 0 if commande in (0xC0, 0xD0) else o[i + 1]
            i += 1 if commande in (0xC0, 0xD0) else 2
            if statut & 0x0F == BATTERIE:
                continue
            if commande in (0x80, 0x90):
                suite.append((tick, "note", a, commande == 0x90 and b > 0))
            elif commande == 0xB0 and a == 64:
                suite.append((tick, "pedale", b >= 64))
        else:
            raise ValueError("événement MIDI sans statut")
    return suite


def _meta(tick, genre, donnees):
    if genre == 0x03:
        return tick, "titre", donnees.decode("latin-1").strip()
    if genre == 0x51 and len(donnees) == 3:
        return tick, "tempo", int.from_bytes(donnees, "big")
    if genre == 0x58 and len(donnees) >= 2:
        return tick, "chiffrage", donnees[0], 1 << donnees[1]
    return None


def _notes(piste, beat):
    ouvertes, notes = {}, []

    def fermer(midi, heure):
        if midi in ouvertes:
            debut = ouvertes.pop(midi)
            notes.append((midi, debut, max(heure, debut + 1 / GRILLE)))

    for e in piste:
        if e[1] == "note":
            fermer(e[2], beat(e[0]))
            if e[3]:
                ouvertes[e[2]] = beat(e[0])
    for midi in list(ouvertes):
        fermer(midi, beat(piste[-1][0]))
    return notes


def _separer(pistes):
    aigue = max(pistes, key=lambda p: sum(n[0] for n in p) / len(p), default=None)

    def main(piste, note):
        droite = note[0] >= DO_CENTRAL if len(pistes) == 1 else piste is aigue
        return "droite" if droite else "gauche"

    return sorted(((main(p, n), n) for p in pistes for n in p), key=lambda x: (x[1][1], x[1][0]))


def _mesures(chiffrages, beat, fin):
    mesures, debut, temps, unite = [], 0.0, 4, 4
    while debut < fin or not mesures:
        while chiffrages and beat(chiffrages[0][0]) <= debut + ECART_NUL:
            _, _, t, u = chiffrages.pop(0)
            temps, unite = (t, u) if t else (temps, unite)
        mesures.append(Mesure(len(mesures) + 1, debut, temps * 4 / unite, temps, unite))
        debut += temps * 4 / unite
    return mesures


def _pedales(suite, beat, fin):
    pedales, debut = [], None
    for tick, _, enfoncee in suite:
        if enfoncee and debut is None:
            debut = beat(tick)
        elif not enfoncee and debut is not None:
            pedales.append((debut, beat(tick)))
            debut = None
    return pedales if debut is None else [*pedales, (debut, fin)]
