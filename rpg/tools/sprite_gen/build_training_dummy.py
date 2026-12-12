"""Builds the training dummy: a straw-stuffed sack on a wooden post, for trying out combat.

Run from anywhere:  python tools/sprite_gen/build_training_dummy.py
Overwrites (through art_lock, so hand-made files are skipped):
  assets/sprites/world/prop_training_dummy.png   one 32x48 frame
Used in Godot by TrainingDummy (scripts/world/training_dummy.gd).
See Documentation/WorldArt.md -> "Training dummy".

The post meets the ground on row BASE_ROW, in the middle of the frame (x 15-16), so the dummy stands
in the middle of its cell like a tree trunk. Colours: the wood is the trees' bark, the sack
burlap tan, the straw the hay yellow of the item icons, the painted target red, all outlined
in the shared navy.
"""
from pathlib import Path
from PIL import Image
import art_lock

PROJECT = Path(__file__).resolve().parents[2]
OUT_FILE = PROJECT / "assets" / "sprites" / "world" / "prop_training_dummy.png"

WIDTH = 32
HEIGHT = 48
# The row where the post meets the ground: its lowest wood pixels are on the row above.
# Must match TrainingDummy.BASE_ROW.
BASE_ROW = 46

COLORS = {
    'o': "#23233d",  # outline (navy, shared by all art)
    'W': "#7a5234",  # wood (tree bark)
    'w': "#5c3a22",  # wood shadow
    'h': "#9a6a40",  # wood highlight
    'S': "#c9a46a",  # sack burlap
    's': "#a5814f",  # sack shadow
    'l': "#e0c58a",  # sack light
    'k': "#7d5f3a",  # sack stitching
    'Y': "#e8c860",  # straw
    'y': "#c9a640",  # straw shadow
    'R': "#c4483e",  # painted target
    'r': "#963a3a",  # target shadow
    'E': "#5c3a22",  # rope
}

# Drawn without outline; the outline is added around everything afterwards.
ART = [
    "................................",  # 0
    "................................",
    "................................",
    "...............Y................",
    ".............YYyY...............",
    "............lSSSSs..............",  # 5
    "...........lSSSSSSs.............",
    "...........SSkSSkSs.............",
    "...........SSSSSSSs.............",
    "...........SSSkkSSs.............",
    "............SSSSSs..............",  # 10
    ".............EEEE...............",
    "..........lSSSSSSSSs............",
    "...YY.whhhhhhhhhhhhhhhhhhhw.yY..",
    "..YyYyWWWWWWWWWWWWWWWWWWWWWYyYy.",
    "...Y..wwwwwwwwwwwwwwwwwwwww..Y..",  # 15
    ".........lSSSSSSSSSSs...........",
    ".........lSSSRRRRSSSs...........",
    ".........lSSRSSSSRSSs...........",
    ".........lSRSSRRSSRSs...........",
    ".........lSRSRRrRSRSs...........",  # 20
    ".........lSRSSRrSSRSs...........",
    ".........lSSRSSSSRSSs...........",
    ".........lSSSRRrrSSSs...........",
    ".........lSSSSSSSSSSs...........",
    "..........EEEEEEEEEE............",  # 25
    "..........yYyYYyYYyY............",
    "...........y.Yy..yY.............",
    "..............hWw...............",
    "..............hWw...............",
    "..............hWw...............",  # 30
    "..............hWw...............",
    "..............hWw...............",
    "..............hWw...............",
    "..............hWw...............",
    "..............hWw...............",  # 35
    "..............hWw...............",
    "..............hWw...............",
    "..............hWw...............",
    "..............hWw...............",
    "..............hWw...............",  # 40
    "..............hWw...............",
    "..............hWw...............",
    ".............hWWww..............",
    "...........hhWWWwwww............",
    "..........hWWWWWWWwww...........",  # 45
    "................................",
    "................................",
]


def hex_rgba(text):
    text = text.lstrip('#')
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def with_outline(art):
    """Adds a navy outline on every empty pixel next to (not diagonal) a filled one."""
    grid = [list(row) for row in art]
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if art[y][x] != '.':
                continue
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                ny, nx = y + dy, x + dx
                if 0 <= ny < HEIGHT and 0 <= nx < WIDTH and art[ny][nx] != '.':
                    grid[y][x] = 'o'
                    break
    return grid


def build():
    assert len(ART) == HEIGHT and all(len(row) == WIDTH for row in ART)
    image = Image.new("RGBA", (WIDTH, HEIGHT), (0, 0, 0, 0))
    for y, row in enumerate(with_outline(ART)):
        for x, ch in enumerate(row):
            if ch != '.':
                image.putpixel((x, y), hex_rgba(COLORS[ch]))
    return image


if __name__ == "__main__":
    if art_lock.save(build(), OUT_FILE):
        print(f"Wrote {OUT_FILE.relative_to(PROJECT)}")
