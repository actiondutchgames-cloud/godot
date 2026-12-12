"""prop_trees_rustle.png: the trees of prop_trees.png with their leaves rustling.

Reads assets/sprites/world/prop_trees.png (so it follows the trees as drawn, also by an
artist) and writes one row per tree (leafy, pine), RUSTLE_FRAMES frames of 64x80 each:
frame 0 is the tree as it is, then a small wave runs through the crown's pixels from left
to right: a narrow diagonal band of pixels sits 1 px to the right, a little further across
each frame. The left side of the tree, the trunk and the rows of the crown next to it
never move. TreeProp plays the frames now and then (WorldArt.md → "Trees").

Rerun after prop_trees.png changes:
    python tools/sprite_gen/build_tree_rustle.py
"""
from pathlib import Path

from PIL import Image

import art_lock

PROJECT = Path(__file__).resolve().parent.parent.parent
SOURCE = PROJECT / "assets/sprites/world/prop_trees.png"
TARGET = PROJECT / "assets/sprites/world/prop_trees_rustle.png"

TREE_W, TREE_H = 64, 80
TREES = 2                 # leafy, pine: the frames of prop_trees.png, left to right
RUSTLE_FRAMES = 7         # the still tree, then the wave at 6 points across the crown
WAVE_WIDTH = 4            # pixels of each row the wave moves at once
WAVE_LEAN = 0.35          # how far behind the front runs at the bottom of the crown (of its width)
STILL_ROWS = 2            # rows of crown just above the first bark that never move
BARK = {(0x7a, 0x52, 0x34), (0x5c, 0x3a, 0x22), (0x3f, 0x26, 0x16), (0x9a, 0x6a, 0x40)}


def first_row(tree, test):
    """The first row of tree with a pixel that passes test, or TREE_H."""
    for y in range(TREE_H):
        if any(test(tree.getpixel((x, y))) for x in range(TREE_W)):
            return y
    return TREE_H


def row_span(tree, y):
    """The first and last filled column of row y, or None if it's empty."""
    filled = [x for x in range(TREE_W) if tree.getpixel((x, y))[3] > 0]
    return (filled[0], filled[-1]) if filled else None


def wave_frame(tree, top, bottom, position):
    """The tree with the wave a position (0 to 1) of the way across the crown: in each row
    the pixels within WAVE_WIDTH of the wave's front sit 1 px to the right (the pixel
    behind the wave is doubled, the one in front of it dropped). The front leans with
    height (WAVE_LEAN), so it runs diagonally. The left edge never moves."""
    frame = tree.copy()
    for y in range(top, bottom):
        span = row_span(tree, y)
        if span is None:
            continue
        left, right = span
        height = (y - top) / max(1, bottom - top - 1)
        front = left + (right + 1 - left) * (position - WAVE_LEAN * height)
        for x in range(left + 2, min(right + 2, TREE_W)):
            if abs(x - front) < WAVE_WIDTH / 2:
                frame.putpixel((x, y), tree.getpixel((x - 1, y)))
    return frame


def rustle_frames(tree):
    """The still tree, then a wave running across its crown from left to right."""
    top = first_row(tree, lambda p: p[3] > 0)
    bottom = first_row(tree, lambda p: p[3] > 0 and p[:3] in BARK) - STILL_ROWS
    frames = [tree]
    moving = RUSTLE_FRAMES - 1
    for i in range(moving):
        # From just inside the left edge until the leaning front has left on the right.
        position = (i + 0.5) / moving * (1.0 + WAVE_LEAN)
        frames.append(wave_frame(tree, top, bottom, position))
    return frames


def build_rustle():
    source = Image.open(SOURCE).convert("RGBA")
    sheet = Image.new("RGBA", (TREE_W * RUSTLE_FRAMES, TREE_H * TREES), (0, 0, 0, 0))
    for row in range(TREES):
        tree = source.crop((row * TREE_W, 0, (row + 1) * TREE_W, TREE_H))
        for column, frame in enumerate(rustle_frames(tree)):
            sheet.paste(frame, (column * TREE_W, row * TREE_H))
    return sheet


if __name__ == "__main__":
    if art_lock.save(build_rustle(), TARGET):
        print(f"Wrote {TARGET.relative_to(PROJECT).as_posix()}")
