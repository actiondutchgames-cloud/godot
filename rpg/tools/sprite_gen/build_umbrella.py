"""Builds the umbrella a character holds in the rain: pulling it out, holding it, putting it away.

Run from anywhere:  python tools/sprite_gen/build_umbrella.py
Overwrites (through art_lock, so hand-made files are skipped):
  assets/sprites/characters/held/char_umbrella_front.png   drawn over the character
  assets/sprites/characters/held/char_umbrella_back.png    drawn behind the character
Used in Godot by HeldUmbrella (scripts/characters/held_umbrella.gd).
See Documentation/CharacterArt.md -> "Held umbrella".

Both sheets share one grid: FRAME x FRAME frames, COLUMNS across (the animation, see FRAMES),
one row per drawn direction (S, SE, E, NE, N, like the part sheets). The character's 32 px
frame sits at CHAR_ORIGIN inside each frame, so the canopy has room above the head.

The canopy is drawn in the grey keys (CharacterArt.md -> Grey keys) and recoloured in Godot;
the shaft and handle are wood (the belt colour), the tip gold, the drip off-white blue.
The back sheet only holds the shaft where it passes behind the head and body; everything
else is in the front sheet.
"""
import math
from pathlib import Path
from PIL import Image
import art_lock

PROJECT = Path(__file__).resolve().parents[2]
OUT = PROJECT / "assets" / "sprites" / "characters" / "held"
FRONT_FILE = OUT / "char_umbrella_front.png"
BACK_FILE = OUT / "char_umbrella_back.png"

FRAME = 48
CHAR_ORIGIN = (8, 16)   # where the character's 32x32 frame sits in an umbrella frame
DIRECTIONS = ["s", "se", "e", "ne", "n"]

# Columns, in order. Must match HeldUmbrella in Godot.
#   0-5  pull out: closed in the hand, swung out, raised up, half open, popped open, settled
#   6    held (the still frame)
#   7-9  held, a drop runs off the canopy's right edge
# Putting it away plays 5..0 backwards.
OPEN_FRAMES = 6
HOLD_FRAME = 6
DRIP_FRAMES = 3
COLUMNS = OPEN_FRAMES + 1 + DRIP_FRAMES

OUTLINE = (0x23, 0x23, 0x3d, 255)
WOOD = (0x6b, 0x42, 0x26, 255)     # the belt colour (ArtStyle.md -> Fixed colours)
GOLD = (0xea, 0xc4, 0x5c, 255)     # buckle / gold trim
DROP = (0xb4, 0xcc, 0xec, 255)     # a drop of rain: no outline, like the effects
KEYS = {"c": (200, 200, 200, 255), "S": (120, 120, 120, 255), "A": (240, 240, 240, 255),
        "w": WOOD, "g": GOLD, "d": DROP}
OUTLINED = set("cSAwg")

# The grip: the character's hand that holds it, as (left x, y) of the 2 px hand in the
# character frame. The character's right hand (left on screen) in every view; in the
# side view the near arm's hand.
HAND = {"s": (9, 24), "se": (9, 24), "e": (13, 24), "ne": (9, 24), "n": (9, 24)}
# Where the canopy's centre line is, in the character frame (the head's middle).
CANOPY_X = {"s": 16, "se": 16, "e": 16, "ne": 16, "n": 16}
# The canopy's bottom edge sits on the top of the hair (rows 7-8), so spiky tips go under it.
RIM_Y = 8
# Whether the handle shows below the fist (it's in front of the body facing the camera).
HANDLE_SHOWS = {"s": True, "se": True, "e": True, "ne": False, "n": False}


class Layer:
    """A FRAME x FRAME grid of labels; outlined and coloured when painted."""

    def __init__(self):
        self.px = {}

    def put(self, x, y, label, over=True):
        x, y = int(round(x)) + CHAR_ORIGIN[0], int(round(y)) + CHAR_ORIGIN[1]
        if 0 <= x < FRAME and 0 <= y < FRAME and (over or (x, y) not in self.px):
            self.px[(x, y)] = label

    def erase(self, x, y):
        self.px.pop((x + CHAR_ORIGIN[0], y + CHAR_ORIGIN[1]), None)

    def paint(self, im, col, row):
        ox, oy = col * FRAME, row * FRAME
        solid = {p for p, l in self.px.items() if l in OUTLINED}
        for (x, y) in solid:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = (x + dx, y + dy)
                if n not in self.px and 0 <= n[0] < FRAME and 0 <= n[1] < FRAME:
                    im.putpixel((ox + n[0], oy + n[1]), OUTLINE)
        for (x, y), label in self.px.items():
            im.putpixel((ox + x, oy + y), KEYS[label])


def canopy(layer, cx, rim, half, height):
    """An open canopy: a dome `half` px either side of the line between columns cx-1 and cx,
    `height` rows tall above its scalloped rim row, with a gold tip on top. Lit from the
    left: an accent highlight top-left, the right edge and two ribs in the shadow tone."""
    top = rim - height
    for y in range(top, rim):
        t = (rim - y - 0.5) / height              # 0 at the rim, 1 at the top
        w = half * math.sqrt(max(0.0, 1.0 - t * t))
        w = max(1, int(round(w)))
        for x in range(cx - w, cx + w):
            layer.put(x, y, "c")
        layer.put(cx + w - 1, y, "S")             # right edge shadow
        # Ribs: from the tip out to a third of the way in from each side.
        for side in (-1, 1):
            rib = cx + side * max(0, int(round(w * 0.45))) - (1 if side < 0 else 0)
            if w > 2 and y > top:
                layer.put(rib, y, "S" if side > 0 else "c")
        if y == top + 1 and w > 3:
            layer.put(cx - w + 1, y, "A")
        if y == top + 2 and w > 4:
            layer.put(cx - w + 1, y, "A")
            layer.put(cx - w + 2, y, "A")
    # Scalloped rim: the points hang one row below between the ribs.
    rim_half = half
    for x in range(cx - rim_half, cx + rim_half):
        if (x - (cx - rim_half)) % 4 in (0, 3):
            continue
        layer.put(x, rim, "S" if x >= cx + rim_half // 3 else "c")
    layer.put(cx - 1, top - 1, "g")
    layer.put(cx - 1, top - 2, "g")


def closed(layer, grip, direction, length=19):
    """A closed umbrella held at grip (x, y) and pointing along direction: a wood shaft,
    the folded canopy (3 px at its widest) along its outer half, a gold tip, and a stub of
    handle the other side of the fist."""
    dx, dy = direction
    n = math.hypot(dx, dy)
    dx, dy = dx / n, dy / n
    px, py = -dy, dx                               # across the shaft
    steps = int(length * 4)
    for i in range(-8, steps + 1):
        s = i / 4
        x, y = grip[0] + dx * s, grip[1] + dy * s
        if s < 0:
            layer.put(x, y, "w")                   # the handle, behind the fist
            continue
        k = s / length
        if 0.3 <= k <= 0.92:
            width = 1.6 if k < 0.75 else 1.0
            for j in (-1, 0, 1):
                if abs(j) <= width - 0.6:
                    lab = "S" if j > 0 else "c"
                    layer.put(x + px * j, y + py * j, lab, over=False)
        layer.put(x, y, "c" if 0.3 <= k <= 0.92 else ("g" if k > 0.95 else "w"),
                  over=not (0.3 <= k <= 0.92))


def handle(layer, d):
    """The shaft's end and its hooked handle under the fist."""
    hx, hy = HAND[d]
    if not HANDLE_SHOWS[d]:
        return
    layer.put(hx + 1, hy + 1, "w")
    layer.put(hx + 1, hy + 2, "w")
    layer.put(hx, hy + 3, "w")
    layer.put(hx - 1, hy + 2, "w")


def shaft_behind(layer, d, top):
    """The shaft from the fist up to the canopy, behind the character (back sheet)."""
    hx, hy = HAND[d]
    x0, y0 = hx + 0.5, hy
    x1, y1 = CANOPY_X[d] - 0.5, top
    steps = int(abs(y0 - y1) * 2)
    for i in range(steps + 1):
        t = i / steps
        layer.put(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, "w")


def keep_fist(layer, d):
    """Clears the hand pixels so the character's own hand shows over the shaft."""
    hx, hy = HAND[d]
    layer.erase(hx, hy)
    layer.erase(hx + 1, hy)


OPEN_HALF, OPEN_HEIGHT = 14, 7


def frames(d):
    """[(front, back)] for every column of one direction."""
    hx, hy = HAND[d]
    grip = (hx + 0.5, hy)
    cx = CANOPY_X[d]
    out = []
    # 0: just pulled out, pointing down past the leg.
    f, b = Layer(), Layer()
    closed(f, grip, (-1.0, 0.75), 12)
    keep_fist(f, d)
    out.append((f, b))
    # 1: swung out to the side and up.
    f, b = Layer(), Layer()
    closed(f, grip, (-1.0, -0.45))
    keep_fist(f, d)
    out.append((f, b))
    # 2: raised up past the head, still closed.
    f, b = Layer(), Layer()
    closed(f, grip, (-0.42, -1.0), 21)
    keep_fist(f, d)
    out.append((f, b))
    # 3: half open; 4: popped open, a row higher and wider; 5: settled.
    for half, height, lift in ((8, 7, 0), (OPEN_HALF + 1, OPEN_HEIGHT, 1), (OPEN_HALF, OPEN_HEIGHT, 0)):
        f, b = Layer(), Layer()
        canopy(f, cx, RIM_Y - lift, half, height)
        handle(f, d)
        shaft_behind(b, d, RIM_Y)
        out.append((f, b))
    # 6: held. 7-9: a drop gathers at the right edge of the rim and falls.
    edge = cx + OPEN_HALF - 2
    for drop in (None, (edge, RIM_Y + 1), (edge, RIM_Y + 3), (edge + 0, RIM_Y + 6)):
        f, b = Layer(), Layer()
        canopy(f, cx, RIM_Y, OPEN_HALF, OPEN_HEIGHT)
        handle(f, d)
        shaft_behind(b, d, RIM_Y)
        if drop:
            f.put(drop[0], drop[1], "d")
            if drop[1] > RIM_Y + 1:
                f.put(drop[0], drop[1] - 1, "d")
        out.append((f, b))
    assert len(out) == COLUMNS
    return out


def build_images():
    size = (FRAME * COLUMNS, FRAME * len(DIRECTIONS))
    front = Image.new("RGBA", size, (0, 0, 0, 0))
    back = Image.new("RGBA", size, (0, 0, 0, 0))
    for row, d in enumerate(DIRECTIONS):
        for col, (f, b) in enumerate(frames(d)):
            f.paint(front, col, row)
            b.paint(back, col, row)
    return front, back


def build():
    front, back = build_images()
    art_lock.save(front, FRONT_FILE)
    art_lock.save(back, BACK_FILE)


if __name__ == "__main__":
    build()
    print(f"Umbrella sheets written to {OUT}")
