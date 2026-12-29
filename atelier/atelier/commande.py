"""La ligne de commande. Elle parle en JSON, une ligne par étape."""
import argparse
import json
import signal
import sys

from atelier.echecs import Echec
from atelier.morceaux import importer, redessiner


def _ecrire(**ligne):
    print(json.dumps(ligne, ensure_ascii=False), flush=True)


def _dire(etape, fait, total):
    _ecrire(etape=etape, fait=fait, total=total)


def principal(arguments=None):
    sys.stdout.reconfigure(encoding="utf-8")
    # Un arrêt demandé par l'app passe par les `finally` : rien ne traîne.
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(130))
    analyseur = argparse.ArgumentParser(prog="atelier", description="Prépare les morceaux de Tok.")
    gestes = analyseur.add_subparsers(dest="geste", required=True)
    geste = gestes.add_parser("importer", help="fait un dossier de morceau à partir d'un fichier")
    geste.add_argument("fichier")
    geste.add_argument("--vers", required=True)
    geste.add_argument("--remplacer", action="store_true")
    geste = gestes.add_parser("redessiner", help="refait les dessins d'un dossier")
    geste.add_argument("dossier")
    a = analyseur.parse_args(arguments)
    try:
        if a.geste == "importer":
            importer(a.fichier, a.vers, _dire, a.remplacer)
        else:
            redessiner(a.dossier, _dire)
    except Echec as e:
        _ecrire(erreur=e.code, message=e.message, detail=e.detail)
        return 1
    _ecrire(etape="fini", fait=1, total=1)
    return 0
