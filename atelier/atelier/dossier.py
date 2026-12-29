"""Écrit un dossier de morceau d'un seul coup : tout ou rien."""
import json
import shutil
from contextlib import contextmanager
from pathlib import Path


def en_json(contenu):
    return json.dumps(contenu, ensure_ascii=False, indent=1) + "\n"


def ecrire(dossier, fichiers):
    """`fichiers` : `{"chemin/relatif": texte ou octets}`."""
    for chemin, contenu in fichiers.items():
        cible = dossier / chemin
        cible.parent.mkdir(parents=True, exist_ok=True)
        if isinstance(contenu, bytes):
            cible.write_bytes(contenu)
        else:
            cible.write_text(contenu, encoding="utf-8", newline="\n")


@contextmanager
def chantier(dossier):
    """Un dossier provisoire à côté de `dossier`, qui le remplace si tout s'est bien passé.

    L'app l'efface elle-même si elle arrête l'atelier de force : son nom est fixe.
    """
    dossier = Path(dossier)
    provisoire = dossier.with_name(f".{dossier.name}.chantier")
    ancien = dossier.with_name(f".{dossier.name}.ancien")
    shutil.rmtree(provisoire, ignore_errors=True)
    provisoire.mkdir(parents=True)
    try:
        yield provisoire
        shutil.rmtree(ancien, ignore_errors=True)
        if dossier.exists():
            dossier.rename(ancien)
        try:
            provisoire.rename(dossier)
        except OSError:
            if ancien.exists():
                ancien.rename(dossier)
            raise
        shutil.rmtree(ancien, ignore_errors=True)
    finally:
        shutil.rmtree(provisoire, ignore_errors=True)
