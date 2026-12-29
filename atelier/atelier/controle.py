"""Repère les mesures douteuses. Il signale, il ne corrige jamais tout seul."""
from collections import defaultdict
from xml.etree.ElementTree import SubElement

from atelier.musicxml import DEMI_TONS
from atelier.partition import ECART_NUL

VERSION = 1
A_VERIFIER, VALIDEE, CORRIGEE = "a_verifier", "validee", "corrigee"
ORDRE_DIESES = "FCGDAEB"


def controler(racine, photo=False):
    """La liste des doutes, dans l'ordre du morceau."""
    doutes = [d for rang, partie in enumerate(racine.findall("part")) for d in _rythme(rang, partie)]
    if photo:
        doutes += [d for rang, partie in enumerate(racine.findall("part")) for d in _alterations(rang, partie)]
    return sorted(doutes, key=lambda d: d["mesure"])


def _main(rang, note):
    return "droite" if rang == 0 and (note.findtext("staff") or "1").strip() == "1" else "gauche"


def _rythme(rang, partie):
    """Une voix qui ne remplit pas sa mesure, ou qui en déborde."""
    lues, divisions, attendue = [], 1.0, 4.0
    for numero, mesure in enumerate(partie.findall("measure"), 1):
        for a in mesure.findall("attributes"):
            divisions = float(a.findtext("divisions") or divisions)
            if a.findtext("time/beats") and a.findtext("time/beat-type"):
                temps = sum(int(t) for t in a.findtext("time/beats").split("+"))
                attendue = temps * 4 / int(a.findtext("time/beat-type"))
        lues.append((numero, mesure.get("implicit") == "yes", attendue, _durees(rang, mesure, divisions)))
    levee = _levee(lues)
    doutes = []
    for numero, implicite, attendue, mains in lues:
        for main, voix in sorted(mains.items()):
            trouvee = _duree_fautive(list(voix.values()), attendue)
            if trouvee is None or implicite or (numero in levee and trouvee < attendue):
                continue
            doutes.append({"genre": "rythme", "mesure": numero, "main": main, "statut": A_VERIFIER,
                           "trouve": trouvee, "attendu": attendue})
    return doutes


def _durees(rang, mesure, divisions):
    """`{main: {voix: heure de fin}}`, en noires depuis le début de la mesure."""
    mains, ici = defaultdict(dict), 0.0
    for e in mesure:
        duree = float(e.findtext("duration") or 0) / divisions
        if e.tag == "backup":
            ici = max(0.0, ici - duree)
        elif e.tag == "forward":
            ici += duree
        elif e.tag == "note" and e.find("grace") is None and e.find("chord") is None:
            ici += duree
            voix = mains[_main(rang, e)]
            cle = e.findtext("voice") or "1"
            voix[cle] = max(voix.get(cle, 0.0), ici)
    return mains


def _duree_fautive(voix, attendue):
    """La première voix doit remplir la mesure. Une voix en plus peut s'arrêter avant, pas déborder."""
    if abs(voix[0] - attendue) > ECART_NUL:
        return voix[0]
    return next((v for v in voix[1:] if v > attendue + ECART_NUL), None)


def _levee(lues):
    """Le début et la fin d'un morceau peuvent se partager une mesure."""
    def longueur(lue):
        return max((v for voix in lue[3].values() for v in voix.values()), default=lue[2])

    if len(lues) < 2:
        return set()
    premiere, derniere = lues[0], lues[-1]
    if longueur(premiere) >= premiere[2] - ECART_NUL:
        return set()
    if abs(longueur(premiere) + longueur(derniere) - derniere[2]) < ECART_NUL:
        return {premiere[0], derniere[0]}
    # Une levée sans fin complémentaire reste une levée.
    return {premiere[0]} if longueur(derniere) >= derniere[2] - ECART_NUL else set()


def _alterations(rang, partie):
    """Une altération hors de la tonalité, et seule dans tout le morceau."""
    vues, armure = defaultdict(list), {}
    for numero, mesure in enumerate(partie.findall("measure"), 1):
        for e in mesure:
            if e.tag == "attributes" and e.findtext("key/fifths"):
                armure = _armure(int(e.findtext("key/fifths")))
            if e.tag == "note" and e.find("pitch") is not None:
                pas, altere = e.findtext("pitch/step"), round(float(e.findtext("pitch/alter") or 0))
                if altere != armure.get(pas, 0):
                    vues[pas, altere].append((numero, e))
    return [{"genre": "alteration", "mesure": numero, "main": _main(rang, e), "statut": A_VERIFIER, "note": e.get("id")}
            for seules in vues.values() if len(seules) == 1 for numero, e in seules]


def _armure(quintes):
    pas = ORDRE_DIESES[:quintes] if quintes >= 0 else ORDRE_DIESES[quintes:]
    return dict.fromkeys(pas, 1 if quintes >= 0 else -1)


def ecrire_hauteur(note, midi, quintes):
    """Écrit la hauteur avec des dièses ou des bémols, selon l'armure."""
    armure = _armure(quintes)
    signes = (0, 1, -1) if quintes >= 0 else (0, -1, 1)
    choix = [(pas, a) for a in signes for pas, ton in DEMI_TONS.items() if (ton + a) % 12 == midi % 12]
    pas, altere = next(((p, a) for p, a in choix if armure.get(p, 0) == a), choix[0])
    hauteur = note.find("pitch")
    hauteur.clear()
    SubElement(hauteur, "step").text = pas
    if altere:
        SubElement(hauteur, "alter").text = str(altere)
    SubElement(hauteur, "octave").text = str((midi - altere) // 12 - 1)
