"""Les règles de la partition, les mêmes que `assemblage.dart` : liaisons, petites notes et pédale."""
from collections import Counter
from dataclasses import asdict, dataclass, field, replace

from atelier.echecs import Echec

VERSION = 1
PETITE_NOTE = 0.125
ECART_NUL = 0.001


@dataclass(frozen=True)
class Mesure:
    numero: int
    debut: float
    duree: float
    temps: int = 4
    unite: int = 4


@dataclass(frozen=True)
class NoteLue:
    id: str
    midi: int
    main: str
    mesure: int
    debut: float
    duree: float
    petite: bool = False
    commence: bool = False
    finit: bool = False
    liees: tuple = ()

    @property
    def fin(self):
        return self.debut + self.duree


@dataclass(frozen=True)
class PartitionLue:
    titre: str
    compositeur: str
    tempo: float
    mesures: list
    notes: list
    pedales: list = field(default_factory=list)


def decrire(lue, dessins):
    """Le contenu de `morceau.json`."""
    if not lue.notes:
        raise Echec("sansNote")
    notes = sorted(_lier(_placer_petites(lue.notes)), key=lambda n: (n.debut, n.midi))
    return {
        "version": VERSION,
        "titre": lue.titre,
        "compositeur": lue.compositeur,
        "tempo": lue.tempo,
        "dessins": dessins,
        "mesures": [asdict(m) for m in lue.mesures],
        "notes": [_decrire_note(n, lue.pedales) for n in notes],
    }


def _decrire_note(n, pedales):
    note = {"id": n.id, "midi": n.midi, "main": n.main, "mesure": n.mesure, "debut": n.debut, "duree": n.duree}
    pedale = next((p for p in pedales if p[0] <= n.fin < p[1] and n.debut < p[1]), None)
    if pedale:
        note["resonance"] = pedale[1] - n.debut
    if n.petite:
        note["petite"] = True
    if n.liees:
        note["liees"] = list(n.liees)
    return note


def _placer_petites(notes):
    reste = Counter((n.main, n.debut) for n in notes if n.petite)
    placees = []
    for n in notes:
        if n.petite:
            rang = reste[(n.main, n.debut)]
            reste[(n.main, n.debut)] -= 1
            n = replace(n, debut=max(0.0, n.debut - rang * PETITE_NOTE), duree=PETITE_NOTE)
        placees.append(n)
    return placees


def _lier(notes):
    ouvertes, finies = {}, []
    for n in sorted(notes, key=lambda n: n.debut):
        cle = (n.main, n.midi)
        avant = ouvertes.get(cle) if n.finit else None
        commence = n.commence
        if avant and abs(avant.fin - n.debut) < ECART_NUL:
            del ouvertes[cle]
            n = replace(avant, duree=avant.duree + n.duree, liees=(*avant.liees, n.id))
        if commence:
            if cle in ouvertes:
                finies.append(ouvertes[cle])
            ouvertes[cle] = n
        else:
            finies.append(n)
    return finies + list(ouvertes.values())
