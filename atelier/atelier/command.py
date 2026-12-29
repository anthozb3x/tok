"""The command line. It speaks JSON, one line per stage."""
import argparse
import json
import signal
import sys

from atelier import pieces
from atelier.failures import Failure


def _write(**line):
    print(json.dumps(line, ensure_ascii=False), flush=True)


def _report(stage, done, total):
    _write(etape=stage, fait=done, total=total)


def main(arguments=None):
    sys.stdout.reconfigure(encoding="utf-8")
    # A stop requested by the app goes through the `finally` blocks: nothing is left behind.
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(130))
    analyzer = argparse.ArgumentParser(prog="atelier", description="Prépare les morceaux de Tok.")
    gestures = analyzer.add_subparsers(dest="geste", required=True)
    gesture = gestures.add_parser("importer", help="fait un dossier de morceau à partir d'un fichier")
    gesture.add_argument("fichier")
    gesture.add_argument("--vers", required=True)
    gesture.add_argument("--remplacer", action="store_true")
    gesture = gestures.add_parser("redessiner", help="refait les dessins d'un dossier")
    gesture.add_argument("dossier")
    gesture = gestures.add_parser("corriger", help="corrige une mesure et refait les dessins")
    gesture.add_argument("dossier")
    gesture.add_argument("--mesure", type=int, required=True)
    gesture.add_argument("--gestes", type=json.loads, required=True, help="les corrections, en JSON")
    gesture = gestures.add_parser("annuler", help="annule la dernière correction")
    gesture.add_argument("dossier")
    gesture = gestures.add_parser("lire-photo", help="fait un dossier de morceau à partir de photos")
    gesture.add_argument("photos", nargs="+")
    gesture.add_argument("--vers", required=True)
    gesture.add_argument("--lecteur", type=json.loads, required=True, help="la commande du module photo, en JSON")
    a = analyzer.parse_args(arguments)
    try:
        if a.geste == "importer":
            pieces.import_piece(a.fichier, a.vers, _report, a.remplacer)
        elif a.geste == "redessiner":
            pieces.redraw(a.dossier, _report)
        elif a.geste == "lire-photo":
            pieces.read_photo(a.photos, a.vers, a.lecteur, _report)
        elif a.geste == "corriger":
            pieces.correct(a.dossier, a.mesure, a.gestes, _report)
        else:
            pieces.cancel(a.dossier, _report)
    except Failure as e:
        _write(erreur=e.code, message=e.message, detail=e.detail)
        return 1
    _write(etape="fini", fait=1, total=1)
    return 0
