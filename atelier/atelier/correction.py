"""Applique des corrections à une mesure, sans toucher aux `id` des autres notes."""
import copy
import xml.etree.ElementTree as ET
from fractions import Fraction

from atelier.controle import ecrire_hauteur
from atelier.echecs import Echec

FIGURES = {4: ("whole", 0), 3: ("half", 1), 2: ("half", 0), 1.5: ("quarter", 1), 1: ("quarter", 0),
           0.75: ("eighth", 1), 0.5: ("eighth", 0), 0.375: ("16th", 1), 0.25: ("16th", 0)}
# Ce qui décrivait l'ancienne note et serait faux sur la nouvelle.
PERIMES = ("tie", "accidental", "stem", "beam", "notations", "notehead", "time-modification", "lyric")
APRES_TYPE = ("staff", "notehead", "stem", "accidental", "time-modification", "beam", "notations", "lyric")


def corriger(racine, numero, gestes):
    """`gestes` : `changer`, `silence`, `supprimer` ou `ajouter`, avec l'`id` de la note visée."""
    for partie in racine.findall("part"):
        mesures = partie.findall("measure")
        if not 1 <= numero <= len(mesures):
            raise Echec("illisible", f"mesure {numero} absente")
        mesure = mesures[numero - 1]
        siens = {n.get("id") for n in mesure.iter("note")}
        ajoutes = {g["id"] for g in gestes if g["geste"] == "ajouter"}
        ici = [g for g in gestes if (g.get("apres") if g["geste"] == "ajouter" else g["id"]) in siens | ajoutes]
        if ici:
            _Mesure(partie, mesure, *_contexte(mesures[:numero])).appliquer(ici)


def _contexte(mesures):
    divisions, quintes = 1.0, 0
    for a in (a for m in mesures for a in m.findall("attributes")):
        divisions = float(a.findtext("divisions") or divisions)
        quintes = int(a.findtext("key/fifths") or quintes)
    return divisions, quintes


class _Mesure:
    def __init__(self, partie, mesure, divisions, quintes):
        self.partie, self.mesure, self.divisions, self.quintes = partie, mesure, divisions, quintes

    def appliquer(self, gestes):
        for g in gestes:
            if g.get("duree"):
                self._affiner(g["duree"])
        retours = self._retours()
        for g in gestes:
            note = next((n for n in self.mesure.findall("note") if n.get("id") == (g.get("apres") or g["id"])), None)
            if note is None:
                raise Echec("illisible", f"note {g['id']} absente")
            getattr(self, "_" + g["geste"])(note, g)
        self._recaler(retours)

    def _affiner(self, duree):
        """Une durée doit tomber juste : on compte plus finement dans toute la partie s'il le faut."""
        facteur = Fraction(duree * self.divisions).limit_denominator(16).denominator
        if facteur == 1:
            return
        for e in self.partie.iter():
            if e.tag in ("divisions", "duration", "offset") and e.text:
                e.text = _entier(float(e.text) * facteur)
        self.divisions *= facteur

    def _retours(self):
        """Où chaque `backup` ramène, en divisions depuis le début de la mesure."""
        ici, retours = 0.0, []
        for e in self.mesure:
            ici += _avance(e)
            if e.tag == "backup":
                ici = max(0.0, ici - float(e.findtext("duration") or 0))
                retours.append((e, ici))
        return retours

    def _recaler(self, retours):
        """Après un changement de durée, chaque `backup` revient au même endroit qu'avant."""
        cibles, ici = dict(retours), 0.0
        for e in list(self.mesure):
            ici += _avance(e)
            if e in cibles:
                ecart = ici - cibles[e]
                e.tag = "backup" if ecart >= 0 else "forward"
                e.find("duration").text = _entier(abs(ecart))
                ici = cibles[e]
                if not ecart:
                    self.mesure.remove(e)

    def _accord(self, note):
        """La note et celles jouées avec elle, la première d'abord."""
        notes = list(self.mesure)
        i = notes.index(note)
        while notes[i].find("chord") is not None:
            i -= 1
        groupe = [notes[i]]
        for e in notes[i + 1:]:
            if e.tag != "note" or e.find("chord") is None:
                break
            groupe.append(e)
        return groupe

    def _changer(self, note, g):
        if "midi" in g:
            silence = note.find("rest")
            if silence is not None:
                silence.tag = "pitch"
            ecrire_hauteur(note, g["midi"], self.quintes)
        for n in self._accord(note) if g.get("duree") else ():
            self._durer(n, g["duree"])
        _nettoyer(note)

    def _durer(self, note, duree):
        if duree not in FIGURES:
            raise Echec("illisible", f"durée {duree}")
        figure, points = FIGURES[duree]
        note.find("duration").text = _entier(duree * self.divisions)
        _nettoyer(note)
        for e in note.findall("type") + note.findall("dot"):
            note.remove(e)
        rang = next((i for i, e in enumerate(note) if e.tag in APRES_TYPE), len(note))
        for i, e in enumerate([ET.Element("type"), *(ET.Element("dot") for _ in range(points))]):
            note.insert(rang + i, e)
        note.find("type").text = figure

    def _silence(self, note, _):
        groupe = self._accord(note)
        if len(groupe) > 1:
            return self._supprimer(note, _)
        hauteur = note.find("pitch")
        if hauteur is not None:
            hauteur.clear()
            hauteur.tag = "rest"
        return _nettoyer(note)

    def _supprimer(self, note, _):
        groupe = self._accord(note)
        if groupe[0] is note and len(groupe) > 1:
            # L'accord garde sa place : la note suivante en devient la première.
            groupe[1].remove(groupe[1].find("chord"))
        self.mesure.remove(note)

    def _ajouter(self, voisine, g):
        neuve = copy.deepcopy(voisine)
        neuve.set("id", g["id"])
        for e in neuve.findall("chord") + neuve.findall("grace"):
            neuve.remove(e)
        derniere = self._accord(voisine)[-1]
        self.mesure.insert(list(self.mesure).index(derniere) + 1, neuve)
        self._changer(neuve, g)


def _nettoyer(note):
    for e in [e for e in note if e.tag in PERIMES]:
        note.remove(e)


def _avance(e):
    if e.tag == "forward" or (e.tag == "note" and e.find("chord") is None and e.find("grace") is None):
        return float(e.findtext("duration") or 0)
    return 0.0


def _entier(x):
    return str(round(x)) if abs(x - round(x)) < 1e-6 else str(x)
