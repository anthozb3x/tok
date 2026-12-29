"""Dessine chaque passage avec Verovio : sur une ligne pour le jeu, en page pour le livre."""
import re

import verovio

from atelier.echecs import Echec

PASSAGE = 4
COMMUN = {"adjustPageHeight": True, "header": "none", "footer": "none", "xmlIdSeed": 1,
          "svgAdditionalAttribute": ["tie@startid"], "pageMarginTop": 20, "pageMarginBottom": 20,
          "pageMarginLeft": 30, "pageMarginRight": 10}
GENRES = {
    "ruban": {"breaks": "none", "adjustPageWidth": True},
    "passages": {"breaks": "auto", "pageWidth": 900, "minLastJustification": 0},
}

# Le nom de la partie prend la place de deux notes et n'apprend rien au pianiste.
_SANS_NOM = re.compile(r"(<part-(?:name|abbreviation)[^>]*>)[^<]*(</part-(?:name|abbreviation)>)")


def dessiner(source, mesures, avancer):
    """Rend `{"ruban/01.svg": "<svg…"}` et appelle `avancer(fait, total)` après chaque dessin."""
    source = _SANS_NOM.sub(r"\1\2", source)
    verovio.enableLog(verovio.LOG_OFF)
    nombre = -(-mesures // PASSAGE)
    dessins = {}
    for genre, reglages in GENRES.items():
        for passage in range(nombre):
            debut = passage * PASSAGE + 1
            dessins[f"{genre}/{passage + 1:02}.svg"] = _dessiner(
                source, reglages, f"{debut}-{min(debut + PASSAGE - 1, mesures)}")
            avancer(len(dessins), nombre * len(GENRES))
    return dessins


def _dessiner(source, reglages, etendue):
    outil = verovio.toolkit()
    outil.setOptions(COMMUN | reglages)
    outil.select({"measureRange": etendue})
    if not outil.loadData(source) or not outil.getPageCount():
        raise Echec("dessin", f"mesures {etendue}")
    if reglages["breaks"] == "auto" and outil.getPageCount() > 1:
        # Un passage tient toujours sur une seule page.
        outil.setOptions({"pageHeight": 60000})
        outil.redoLayout()
    return outil.renderToSVG(1)
