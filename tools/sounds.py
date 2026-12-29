#!/usr/bin/env python3
"""Fabrique la version légère du piano : 30 notes, 4 niveaux de force, en OGG, dans app/assets/sons/.

python tools/sounds.py <dossier des .wav de Salamander Grand Piano V3>

La banque : https://freepats.zenvoid.org/Piano/acoustic-grand-piano.html (44 kHz, 16 bits). Il faut ffmpeg.
"""
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

SOUNDS = Path(__file__).resolve().parent.parent / "app/assets/sons"
NOTES = {"A": 9, "C": 0, "D#": 3, "F#": 6}
LAYERS = {1: 4, 2: 8, 3: 12, 4: 16}
LOW, HIGH = 21, 108
MAX_SIZE = 60_000_000


def ffmpeg(*arguments):
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *map(str, arguments)], check=True)


def convert(source, midi, layer):
    # Une corde grave sonne longtemps, une aiguë s'éteint vite.
    duration = 15 - 11 * (midi - LOW) / (HIGH - LOW)
    filter = f"silenceremove=start_periods=1:start_threshold=-60dB,atrim=0:{duration:.2f},afade=t=out:st={duration - 1.5:.2f}:d=1.5"
    ffmpeg("-i", source, "-af", filter, "-c:a", "libvorbis", "-q:a", 3, "-bitexact", SOUNDS / f"{midi}_{layer}.ogg")


def click(name, frequency):
    ffmpeg("-f", "lavfi", "-i", f"sine=frequency={frequency}:duration=0.06", "-af", "afade=t=out:st=0.005:d=0.055,volume=6dB",
           "-c:a", "libvorbis", "-q:a", 3, "-bitexact", SOUNDS / f"{name}.ogg")


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    source = Path(sys.argv[1])
    SOUNDS.mkdir(parents=True, exist_ok=True)
    jobs = [(source / f"{note}{octave}v{level}.wav", (octave + 1) * 12 + tone, layer)
               for octave in range(9) for note, tone in NOTES.items() for layer, level in LAYERS.items()]
    jobs = [t for t in jobs if LOW <= t[1] <= HIGH]
    with ThreadPoolExecutor() as thread:
        list(thread.map(lambda t: convert(*t), jobs))
    click("tic", 1600)
    click("tac", 1100)
    size = sum(f.stat().st_size for f in SOUNDS.glob("*.ogg"))
    print(f"{len(jobs)} sons, {size / 1e6:.1f} Mo")
    if size > MAX_SIZE:
        raise SystemExit("Trop lourd : moins de 60 Mo en tout.")


if __name__ == "__main__":
    main()
