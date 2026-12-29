"""Draws every passage with Verovio: on one line for playing, as a page for the book."""
import re

import verovio

from atelier.failures import Failure

PASSAGE = 4
COMMON = {"adjustPageHeight": True, "header": "none", "footer": "none", "xmlIdSeed": 1,
          "svgAdditionalAttribute": ["tie@startid"], "pageMarginTop": 20, "pageMarginBottom": 20,
          "pageMarginLeft": 30, "pageMarginRight": 10}
KINDS = {
    "ruban": {"breaks": "none", "adjustPageWidth": True},
    "passages": {"breaks": "auto", "pageWidth": 900, "minLastJustification": 0},
}

# The part name takes the room of two notes and teaches the pianist nothing.
_UNNAMED = re.compile(r"(<part-(?:name|abbreviation)[^>]*>)[^<]*(</part-(?:name|abbreviation)>)")


def draw(source, measures, advance):
    """Returns `{"ruban/01.svg": "<svg…"}` and calls `advance(done, total)` after each drawing."""
    source = _UNNAMED.sub(r"\1\2", source)
    verovio.enableLog(verovio.LOG_OFF)
    number = -(-measures // PASSAGE)
    drawings = {}
    for kind, settings in KINDS.items():
        for passage in range(number):
            start = passage * PASSAGE + 1
            drawings[f"{kind}/{passage + 1:02}.svg"] = _draw(
                source, settings, f"{start}-{min(start + PASSAGE - 1, measures)}")
            advance(len(drawings), number * len(KINDS))
    return drawings


def _draw(source, settings, span):
    tool = verovio.toolkit()
    tool.setOptions(COMMON | settings)
    tool.select({"measureRange": span})
    if not tool.loadData(source) or not tool.getPageCount():
        raise Failure("dessin", f"mesures {span}")
    if settings["breaks"] == "auto" and tool.getPageCount() > 1:
        # A passage always fits on a single page.
        tool.setOptions({"pageHeight": 60000})
        tool.redoLayout()
    return tool.renderToSVG(1)
