"""Keeps the sound generator from overwriting sounds that were made or recorded by hand.

build_sounds.py saves every WAV through save() below. A file listed in hand_made.txt (next to
this script) is never written: the generator prints that it skipped it and carries on. So once
a sound designer replaces a file, add its path to hand_made.txt and rerunning the generator
leaves their work alone. The same rule as tools/sprite_gen/art_lock.py for art.
See Documentation/Audio.md.
"""
from pathlib import Path

import synth

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parent.parent
HAND_MADE = HERE / "hand_made.txt"


def hand_made():
    """The project-relative paths (forward slashes) listed in hand_made.txt."""
    if not HAND_MADE.exists():
        return set()
    paths = set()
    for line in HAND_MADE.read_text(encoding="utf-8").splitlines():
        line = line.split("#", 1)[0].strip().replace("\\", "/")
        if line:
            paths.add(line.removeprefix("res://"))
    return paths


def relative(path):
    path = Path(path).resolve()
    try:
        return path.relative_to(PROJECT).as_posix()
    except ValueError:
        return path.as_posix()


def save(samples, path, loop=False):
    """Writes a generated sound to path, unless that file is hand-made. Returns whether it was
    written."""
    if relative(path) in hand_made():
        print(f"Skipped {relative(path)}: listed in tools/sound_gen/hand_made.txt (hand-made sound)")
        return False
    synth.write_wav(path, samples, loop)
    return True
