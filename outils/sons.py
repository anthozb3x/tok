#!/usr/bin/env python3
"""Fabrique la version légère du piano : 30 notes, 4 niveaux de force, en OGG, dans app/assets/sons/.

python outils/sons.py <dossier des .wav de Salamander Grand Piano V3>

La banque : https://freepats.zenvoid.org/Piano/acoustic-grand-piano.html (44 kHz, 16 bits). Il faut ffmpeg.
"""
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

SONS = Path(__file__).resolve().parent.parent / "app/assets/sons"
NOTES = {"A": 9, "C": 0, "D#": 3, "F#": 6}
COUCHES = {1: 4, 2: 8, 3: 12, 4: 16}
GRAVE, AIGU = 21, 108
TAILLE_MAX = 60_000_000


def ffmpeg(*arguments):
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *map(str, arguments)], check=True)


def convertir(source, midi, couche):
    # Une corde grave sonne longtemps, une aiguë s'éteint vite.
    duree = 15 - 11 * (midi - GRAVE) / (AIGU - GRAVE)
    filtre = f"silenceremove=start_periods=1:start_threshold=-60dB,atrim=0:{duree:.2f},afade=t=out:st={duree - 1.5:.2f}:d=1.5"
    ffmpeg("-i", source, "-af", filtre, "-c:a", "libvorbis", "-q:a", 3, "-bitexact", SONS / f"{midi}_{couche}.ogg")


def clic(nom, frequence):
    ffmpeg("-f", "lavfi", "-i", f"sine=frequency={frequence}:duration=0.06", "-af", "afade=t=out:st=0.005:d=0.055,volume=6dB",
           "-c:a", "libvorbis", "-q:a", 3, "-bitexact", SONS / f"{nom}.ogg")


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    source = Path(sys.argv[1])
    SONS.mkdir(parents=True, exist_ok=True)
    travaux = [(source / f"{note}{octave}v{niveau}.wav", (octave + 1) * 12 + ton, couche)
               for octave in range(9) for note, ton in NOTES.items() for couche, niveau in COUCHES.items()]
    travaux = [t for t in travaux if GRAVE <= t[1] <= AIGU]
    with ThreadPoolExecutor() as fil:
        list(fil.map(lambda t: convertir(*t), travaux))
    clic("tic", 1600)
    clic("tac", 1100)
    taille = sum(f.stat().st_size for f in SONS.glob("*.ogg"))
    print(f"{len(travaux)} sons, {taille / 1e6:.1f} Mo")
    if taille > TAILLE_MAX:
        raise SystemExit("Trop lourd : moins de 60 Mo en tout.")


if __name__ == "__main__":
    main()
