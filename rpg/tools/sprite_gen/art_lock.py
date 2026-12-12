"""Keeps the generators from overwriting art that was drawn by hand.

Every generator saves its PNGs through save() below. A file listed in hand_made.txt (next
to this script) is never written: the generator prints that it skipped it and carries on.
So once an artist replaces a sheet, add its path to hand_made.txt and rerunning any
generator leaves their work alone. See Documentation/ArtAssets.md.
"""
from pathlib import Path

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


def _relative(path):
    path = Path(path).resolve()
    try:
        return path.relative_to(PROJECT).as_posix()
    except ValueError:
        return path.as_posix()


def is_hand_made(path):
    return _relative(path) in hand_made()


def save(image, path):
    """Save a generated image to path, unless that file is hand-made. Returns whether it
    was written."""
    if is_hand_made(path):
        print(f"Skipped {_relative(path)}: listed in tools/sprite_gen/hand_made.txt (hand-made art)")
        return False
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    image.save(path)
    return True
