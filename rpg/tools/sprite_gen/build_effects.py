"""Builds the small effect sprites characters use: the ground shadow, the dust puff, the
slash and stab of an auto attack, and the projectiles of weapons that shoot or throw.

Run from anywhere:  python tools/sprite_gen/build_effects.py
Overwrites assets/sprites/effects/fx_ground_shadow.png, fx_dust_puff.png, fx_attack_slash.png,
fx_attack_stab.png and fx_projectile_<kind>.png (arrow, dagger, bolt).
Used in Godot by GroundShadow and DustPuffs (scripts/characters/, Documentation/CharacterArt.md)
and AttackView (scripts/components/combat/, Documentation/Combat.md).

Attack sheets: ATTACK_FRAMES columns x 2 rows of ATTACK_SIZE x ATTACK_SIZE. Row 0 points right
(the attacker on the left), row 1 down-right; Godot turns them in quarter turns for the other six
directions, so no pixel is ever rotated by a fraction of a turn.

Projectile sheets: frames x 2 rows of PROJECTILE_SIZE, the same rule: row 0 flies right, row 1
down-right, the middle of the frame on the projectile's middle. Navy outline, like the weapons.
"""
import math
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


# Attacks: a white-hot core with a warm gold edge, no outline (light, like the dust).
ATTACK_SIZE = 32
ATTACK_FRAMES = 4
ATTACK_CORE = (0xff, 0xfb, 0xf0, 255)
ATTACK_EDGE = (0xf2, 0xd2, 0x7a, 230)
ATTACK_FADE = (0xf2, 0xd2, 0x7a, 140)
# Slash: a crescent bulging away from the attacker, swept from top to bottom. Per frame: the arc's
# start and end angle (degrees, 0 = straight ahead, positive = down), its thickness in px at the
# middle, and whether it's fading.
SLASH_RADIUS = 10.0
SLASH_FRAMES = [(-70, -10, 2.0, False), (-75, 60, 3.5, False),
                (-40, 80, 2.5, True), (20, 85, 1.5, True)]
# Stab: a streak ahead along the thrust with a star of light at its tip. Per frame: the streak's
# start and end (px from the middle, ahead is positive), its half-width, the star's size (0 none)
# and whether it's fading.
STAB_FRAMES = [(-12, -2, 0.8, 0, False), (-10, 9, 1.4, 4, False), (-2, 12, 1.0, 3, True),
               (8, 13, 0.6, 2, True)]


def _paint(im, column, row, inside, fading):
    """Paints a set of pixels into one frame: the core, with the gold edge where it meets the
    outside (fading: all edge colour, dimmer)."""
    for x, y in inside:
        if not (0 <= x < ATTACK_SIZE and 0 <= y < ATTACK_SIZE):
            continue
        edge = any((x + dx, y + dy) not in inside for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        colour = ATTACK_FADE if fading else (ATTACK_EDGE if edge else ATTACK_CORE)
        im.putpixel((column * ATTACK_SIZE + x, row * ATTACK_SIZE + y), colour)


def _pixels(test, angle):
    """Pixels of a frame whose centres pass test(ahead, across) once turned by angle (degrees,
    0 = pointing right): ahead along the attack, across it (positive down)."""
    turn = math.radians(angle)
    middle = ATTACK_SIZE / 2.0
    out = set()
    for y in range(ATTACK_SIZE):
        for x in range(ATTACK_SIZE):
            px, py = x + 0.5 - middle, y + 0.5 - middle
            ahead = px * math.cos(turn) + py * math.sin(turn)
            across = -px * math.sin(turn) + py * math.cos(turn)
            if test(ahead, across):
                out.add((x, y))
    return out


def slash():
    im = Image.new("RGBA", (ATTACK_SIZE * ATTACK_FRAMES, ATTACK_SIZE * 2), (0, 0, 0, 0))
    for row, angle in enumerate((0, 45)):
        for column, (start, end, thickness, fading) in enumerate(SLASH_FRAMES):
            def test(ahead, across, start=start, end=end, thickness=thickness):
                # the arc is centred a little behind the middle, so it bulges ahead of it
                distance = math.hypot(ahead + 4.0, across)
                bearing = math.degrees(math.atan2(across, ahead + 4.0))
                if not start <= bearing <= end:
                    return False
                # thickest in the middle of its sweep, tapering to points at both ends
                along = (bearing - start) / (end - start)
                half = thickness * math.sin(math.pi * along) * 0.5 + 0.35
                return abs(distance - SLASH_RADIUS) <= half
            _paint(im, column, row, _pixels(test, angle), fading)
    return im


def stab():
    im = Image.new("RGBA", (ATTACK_SIZE * ATTACK_FRAMES, ATTACK_SIZE * 2), (0, 0, 0, 0))
    for row, angle in enumerate((0, 45)):
        for column, (start, end, half_width, star, fading) in enumerate(STAB_FRAMES):
            def test(ahead, across, start=start, end=end, half_width=half_width, star=star):
                if start <= ahead <= end:
                    # narrows toward the back of the streak
                    width = half_width * (0.4 + 0.6 * (ahead - start) / (end - start))
                    if abs(across) <= width + 0.2:
                        return True
                if star:
                    tip_ahead, tip_across = ahead - end, across
                    on_cross = (abs(tip_across) < 0.6 and abs(tip_ahead) <= star) or (
                        abs(tip_ahead) < 0.6 and abs(tip_across) <= star)
                    return on_cross
                return False
            _paint(im, column, row, _pixels(test, angle), fading)
    return im


# Projectiles, drawn along their flight from tail to tip: each step is (colour key, how many
# pixels to each side of the line). Keys: PROJECTILE_COLORS.
PROJECTILE_SIZE = 16
PROJECTILE_COLORS = {
    "w": (0x9a, 0x6a, 0x3c, 255),   # wood
    "f": (0xe8, 0xe0, 0xd0, 255),   # feather
    "r": (0xc0, 0x40, 0x30, 255),   # red feather
    "s": (0xc8, 0xd0, 0xd8, 255),   # steel
    "t": (0xff, 0xfb, 0xf0, 255),   # glint
    "g": (0xea, 0xc4, 0x5c, 255),   # gold guard
    "h": (0x6b, 0x42, 0x26, 255),   # grip
}
NAVY = (0x23, 0x23, 0x3d, 255)
ARROW = [("r", 1), ("f", 1), ("f", 1), ("w", 0), ("w", 0), ("w", 0), ("w", 0), ("w", 0),
         ("w", 0), ("s", 1), ("s", 0), ("t", 0)]
THROWN_DAGGER = [("h", 0), ("h", 0), ("g", 1), ("s", 0), ("s", 0), ("s", 0), ("t", 0)]
# A wand's bolt: a bright core in a pulsing glow, with a short fading trail. Per frame: glow
# radius.
BOLT_CORE = (0xf6, 0xf0, 0xff, 255)
BOLT_GLOW = (0xa8, 0x84, 0xf4, 220)
BOLT_TRAIL = (0xa8, 0x84, 0xf4, 120)
BOLT_FRAMES = [2.2, 2.7, 3.0, 2.5]


def _outlined(im, x0, y0):
    """Adds a navy outline around the drawn pixels of one frame (4-neighbours)."""
    px = im.load()
    size = PROJECTILE_SIZE
    solid = {(x, y) for x in range(size) for y in range(size) if px[x0 + x, y0 + y][3] > 200}
    for x in range(size):
        for y in range(size):
            if px[x0 + x, y0 + y][3] == 0 and any(
                    (x + dx, y + dy) in solid for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                px[x0 + x, y0 + y] = NAVY


def line_projectile(steps):
    """A one-frame sheet of a projectile drawn along its flight (steps from tail to tip),
    centred in the frame: straight right in row 0, diagonally down-right in row 1."""
    size = PROJECTILE_SIZE
    im = Image.new("RGBA", (size, size * 2), (0, 0, 0, 0))
    px = im.load()
    start = (size - len(steps)) // 2
    for row, (along, across) in enumerate((((1, 0), (0, 1)), ((1, 1), (1, -1)))):
        mid = size // 2 if row == 0 else start
        for i, (key, half) in enumerate(steps):
            cx = start + along[0] * i
            cy = mid + along[1] * i
            for k in range(-half, half + 1):
                x, y = cx + across[0] * k, cy + across[1] * k
                if 0 <= x < size and 0 <= y < size:
                    px[x, y + row * size] = PROJECTILE_COLORS[key]
        _outlined(im, 0, row * size)
    return im


def bolt():
    """The wand's bolt: len(BOLT_FRAMES) frames x 2 rows."""
    size = PROJECTILE_SIZE
    im = Image.new("RGBA", (size * len(BOLT_FRAMES), size * 2), (0, 0, 0, 0))
    px = im.load()
    for column, glow in enumerate(BOLT_FRAMES):
        for row, (dx, dy) in enumerate(((1, 0), (0.7071, 0.7071))):
            cx, cy = size / 2 + 1.5 * dx, size / 2 + 1.5 * dy
            for y in range(size):
                for x in range(size):
                    rx, ry = x + 0.5 - cx, y + 0.5 - cy
                    distance = math.hypot(rx, ry)
                    behind = -(rx * dx + ry * dy)
                    side = abs(rx * dy - ry * dx)
                    colour = None
                    if distance <= 1.3:
                        colour = BOLT_CORE
                    elif distance <= glow:
                        colour = BOLT_GLOW
                    elif 0 < behind < 6 + column % 2 and side < 1.2 - behind / 8:
                        colour = BOLT_TRAIL
                    if colour:
                        px[column * size + x, row * size + y] = colour
    return im


def build():
    OUT.mkdir(parents=True, exist_ok=True)
    art_lock.save(shadow(), OUT / "fx_ground_shadow.png")
    art_lock.save(dust(), OUT / "fx_dust_puff.png")
    art_lock.save(slash(), OUT / "fx_attack_slash.png")
    art_lock.save(stab(), OUT / "fx_attack_stab.png")
    art_lock.save(line_projectile(ARROW), OUT / "fx_projectile_arrow.png")
    art_lock.save(line_projectile(THROWN_DAGGER), OUT / "fx_projectile_dagger.png")
    art_lock.save(bolt(), OUT / "fx_projectile_bolt.png")


if __name__ == "__main__":
    build()
    print(f"Effect sprites written to {OUT}")
