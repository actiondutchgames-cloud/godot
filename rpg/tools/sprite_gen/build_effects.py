"""Builds the small effect sprites characters use: the ground shadow and the dust puff.

Run from anywhere:  python tools/sprite_gen/build_effects.py
Overwrites assets/sprites/effects/fx_ground_shadow.png and fx_dust_puff.png.
Used in Godot by GroundShadow and DustPuffs (scripts/characters/). See Documentation/CharacterArt.md.
"""
from pathlib import Path
from PIL import Image
import art_lock

PROJECT = Path(__file__).resolve().parents[2]
OUT = PROJECT / "assets" / "sprites" / "effects"

# Flat navy, see-through. Centred on the feet (column 16, row 30 of a character frame).
SHADOW_COLOR = (0x23, 0x23, 0x3d, 80)
SHADOW = ["....xxxxxxxxxx....",
          ".xxxxxxxxxxxxxxxx.",
          "xxxxxxxxxxxxxxxxxx",
          ".xxxxxxxxxxxxxxxx.",
          "....xxxxxxxxxx...."]

# Dust: off-white with a warm shade on the right and bottom (light from the left), no outline,
# so it reads as soft. Each frame is a few round blobs: (centre x, centre y, radius).
DUST_LIGHT = (0xff, 0xfb, 0xf0, 255)
DUST_SHADE = (0xd8, 0xd0, 0xc0, 255)
DUST_SIZE = 8
DUST_FRAMES = [
    [(4, 5, 1.6)],
    [(3, 5, 2.0), (5.5, 4.5, 1.6)],
    [(2.5, 4.5, 2.0), (5.5, 4, 2.2)],
    [(2, 3.5, 1.0), (6, 3, 1.2)],
]


def shadow():
    im = Image.new("RGBA", (len(SHADOW[0]), len(SHADOW)), (0, 0, 0, 0))
    for y, row in enumerate(SHADOW):
        for x, ch in enumerate(row):
            if ch == 'x':
                im.putpixel((x, y), SHADOW_COLOR)
    return im


def dust():
    im = Image.new("RGBA", (DUST_SIZE * len(DUST_FRAMES), DUST_SIZE), (0, 0, 0, 0))
    for f, blobs in enumerate(DUST_FRAMES):
        inside = {(x, y) for y in range(DUST_SIZE) for x in range(DUST_SIZE)
                  if any((x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r for cx, cy, r in blobs)}
        for x, y in inside:
            edge = (x + 1, y) not in inside or (x, y + 1) not in inside
            im.putpixel((f * DUST_SIZE + x, y), DUST_SHADE if edge else DUST_LIGHT)
    return im


def build():
    OUT.mkdir(parents=True, exist_ok=True)
    art_lock.save(shadow(), OUT / "fx_ground_shadow.png")
    art_lock.save(dust(), OUT / "fx_dust_puff.png")


if __name__ == "__main__":
    build()
    print(f"Effect sprites written to {OUT}")
