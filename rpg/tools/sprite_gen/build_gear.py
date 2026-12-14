"""Builds the sheets that show equipped items on a character.

Run from anywhere:  python tools/sprite_gen/build_gear.py
Writes assets/sprites/characters/gear/ (overwrites, through art_lock). See
Documentation/CharacterArt.md -> "Equipment on the character".

Sheets per item:
  char_gear_<item id>.png       worn items (not weapons or shields): 62 columns x 8 rows of 32x32,
                                exactly the part sheet grid (build_parts.py ANIMS and DIRS). Godot bakes it into the character's frames like a
                                customization part, so it follows every pose of every animation.
  char_gear_<item id>_grip.png  the same with both hands on a two-handed weapon (build_parts.py
                                Frame grip), for worn items whose look changes that way (sleeves,
                                gloves). Baked instead while a two-handed weapon is out.
  char_gear_<item id>_held.png  weapons and shields: 65 columns x 8 rows of 64x64 (HELD), the
                                character's 32x32 frame in the middle, so long weapons have room.
                                Columns 0-61: the item in the hand in each of the character's
                                frames (in both hands for TWO_HANDED items; swung or thrust in the
                                attack frames, ATTACK_STYLES, OFF_ATTACK_STYLES). Columns 62-64:
                                taking it out, over
                                the idle pose; putting it away plays them backwards. (Before the
                                roll was added on 2026-12-12 these were 0-43 and 44-46; before the
                                attack on 2026-12-13, 0-49 and 50-52; before the ready stance on
                                2026-12-14, 0-53 and 54-56; before the off-hand attack the same day,
                                0-57 and 58-60.)
                                Godot draws it over the character, or behind it in the NE, N and
                                NW rows (EquipmentLook.BEHIND_ROWS).

Every frame is cut from the same labelled pieces build_parts.py uses (Frame), so a cap sits on
the head however it bobs, a sword stays in the hand however the arm swings, and lying frames are
turned like the body. Gear is drawn in its item's own fixed colours (the ones its 16x16 icon uses,
build_item_icons.py), not in grey keys: an item looks the same on everyone.

New items get a drawing function in WORN, and weapons and off-hand items an entry in DRAW_POSES
(which makes them held items). Most weapons are an upright pattern in WEAPONS drawn by
line_weapon(), which finds the hand in each frame and lays the pattern along the direction the
weapon points from it; two-handed ones are also in TWO_HANDED_POSES (how they're held).

Held weapons: the main hand is the character's right hand (left on screen in the S and SE
views, the near hand in E, right on screen in NE and N); the shield is on the left arm. The west
rows are flipped copies of the east ones, but in SW and NW drawn with the hands swapped first
(main_side(), off_side()), so the weapon stays in the right hand (CharacterArt.md -> Directions).
"""
import math
from pathlib import Path
from PIL import Image
import art_lock
from build_parts import (Frame, COLS, DIRS, W, NAVY, GLINT, EYES, HEAD_DROP, LIE_SHIFT, FRONT_ARMS, blank,
                         n4, outline_from, shift, frames, roll_turn, ROLL_PIVOT)

PROJECT = Path(__file__).resolve().parents[2]
ROOT = PROJECT / "assets" / "sprites" / "characters" / "gear"
DRAW_COLUMNS = 3
# Held sheets (weapons, shields): frames of HELD x HELD with the character's 32x32 frame in the
# middle, PAD from each edge, so long weapons aren't cut off at the frame's edge.
HELD = 64
PAD = (HELD - W) // 2


def hex_rgba(value):
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


# letter -> (base, shadow). The rightmost pixel of a run of one letter takes the shadow (light from
# the left, ArtStyle.md rule 2); None: never shaded (thin blades, small details).
# Same colours as the item icons (build_item_icons.py MATERIALS).
MATERIALS = {
    "B": ("#c3c9d6", None),       # steel blade
    "H": ("#eef0f6", None),       # steel highlight (blade tip)
    "S": ("#c3c9d6", "#8b93a6"),  # steel rim
    "R": ("#a8907a", None),       # rusty blade
    "r": ("#d0c0a8", None),       # rusty highlight
    "W": ("#8a6440", "#6b4a2e"),  # wood
    "L": ("#5c3a22", "#432817"),  # leather
    "T": ("#9a6a40", "#7a5030"),  # tan leather
    "E": ("#6b4226", None),       # belt / strap / cord
    "G": ("#eac45c", "#c09a3a"),  # gold
    "C": ("#3f9a5c", "#2f7a48"),  # green cloth (padded tunic)
    "K": ("#2f7a48", None),       # green cloth stitching
    "U": ("#3d5a8a", "#2d446b"),  # blue cloth (cloth trousers)
    "N": ("#e8dcc0", "#c4b48e"),  # bone
    "J": ("#4f7fd0", None),       # blue gem
    "D": ("#6e7688", None),       # dark steel (plate rims, gaps)
    "Q": ("#a6adbb", None),       # chainmail, light links
    "q": ("#7d8596", None),       # chainmail, dark links
    "P": ("#5b4a9a", "#463878"),  # purple cloth (wizard)
    "F": ("#4a6b3a", "#36502a"),  # forest green cloth (archer cloak)
    "f": ("#36502a", None),       # the inside of the hood, round the face
    "V": ("#a83c3c", "#842c2c"),  # red book cover
    "Y": ("#f2e6c8", None),       # book pages
    "Z": ("#e8e0d0", None),       # bowstring, bow tips
}
# Pixels of this colour in a gear sheet are not drawn: they erase what the layers under the gear
# drew there (CharacterSpriteBaker.KEY_CLEAR). Pure magenta, which no art uses.
CLEAR = 'M'
FIXED = {"o": NAVY, "w": GLINT, CLEAR: (255, 0, 255, 255),
         # See-through navy: shade over whatever is under it (the hood's shadow on the face), so it
         # works on every skin tone. 'z' darker, '~' lighter.
         "z": NAVY[:3] + (130,), "~": NAVY[:3] + (70,)}
# Every hair style (build_parts.py PARTS): a cap hides any of them sticking out over it.
HAIR_STYLES = ("short", "classic", "long", "spiky")


def colour(grid):
    """Grid of material letters and 'o' -> {(x, y): RGBA}."""
    out = {}
    size = len(grid)
    for y in range(size):
        for x in range(size):
            ch = grid[y][x]
            if ch == '.':
                continue
            if ch in FIXED:
                out[x, y] = FIXED[ch]
                continue
            base, shadow = MATERIALS[ch]
            is_right_edge = x + 1 >= size or grid[y][x + 1] != ch
            out[x, y] = hex_rgba(shadow if (shadow and is_right_edge) else base)
    return out


# ------------------------------------------------------------------ frame helpers

def labels(f):
    """Every label of the frame in one grid (legs under torso under head under raised hands)."""
    g = blank()
    for piece in (f.legs, f.torso, f.head, f.hands):
        for y in range(W):
            for x in range(W):
                if piece[y][x] != '.':
                    g[y][x] = piece[y][x]
    return g


def hand_pixels(f, side):
    """The hand pixels ('x' in the torso) on one side of the screen: 'l', 'r' or 'any'."""
    out = []
    for y in range(W):
        for x in range(W):
            if f.torso[y][x] != 'x':
                continue
            if side == 'any' or (side == 'l') == (x < W // 2):
                out.append((x, y))
    return out


# Which hand (side of the screen) holds the main hand and off hand item in each drawn view
# (Frame.d). Ask main_side() and off_side(), which swap them in the SW and NW frames.
MAIN_SIDE = {"s": 'l', "se": 'l', "e": 'any', "ne": 'r', "n": 'r'}
OFF_SIDE = {"s": 'r', "se": 'r', "e": None, "ne": 'l', "n": 'l'}
OTHER_SIDE = {'l': 'r', 'r': 'l'}


def main_side(f):
    """The side of the screen of the hand holding the main-hand item in a frame, before the west
    views' flip: in SW and NW the other hand (build_parts.HAND_SWAPPED), so after the flip it's
    still the character's right hand."""
    side = MAIN_SIDE[f.d]
    return OTHER_SIDE.get(side, side) if f.hands_swapped else side


def off_side(f):
    """The same for the off hand (the shield)."""
    side = OFF_SIDE[f.d]
    return OTHER_SIDE.get(side, side) if f.hands_swapped else side
# Views where the shield shows its back (the strap side) and the hand is in front of it.
BACK_VIEWS = ("n", "ne")


def grip(f, side):
    """(x, y, outward) of a hand: its outermost pixel and the direction away from the body
    (-1 left, +1 right; in the side view always +1, forward). None if that hand is not at the
    character's side (raised over the head while climbing)."""
    pixels = hand_pixels(f, side)
    if not pixels:
        if f.grip and f.d in BACK_VIEWS and side == main_side(f):
            # both hands on a two-handed weapon in front of the body, out of sight: the weapon
            # is held where the right forearm goes forward (and drawn behind the body)
            if side == 'l':
                return min(FRONT_ARMS[f.d][0][0]), 23 + f.bob, -1
            return max(FRONT_ARMS[f.d][1][0]), 23 + f.bob, 1
        return None
    if side == 'l':
        x = min(p[0] for p in pixels)
        return x, max(p[1] for p in pixels), -1
    x = max(p[0] for p in pixels)
    return x, max(p[1] for p in pixels), 1


def pad_of(g):
    """How far a grid's frame is from its corner: 0 for a 32x32 frame grid, PAD on a held
    canvas. Every helper takes frame coordinates on either."""
    return (len(g) - W) // 2


def canvas():
    """An empty held canvas (HELD x HELD, the frame in its middle)."""
    return [['.'] * HELD for _ in range(HELD)]


def get(g, x, y):
    """The letter at a pixel (frame coordinates), '.' off the grid."""
    pad = pad_of(g)
    if 0 <= x + pad < len(g) and 0 <= y + pad < len(g):
        return g[y + pad][x + pad]
    return '.'


def put(g, x, y, ch):
    pad = pad_of(g)
    if 0 <= x + pad < len(g) and 0 <= y + pad < len(g):
        g[y + pad][x + pad] = ch


def outline(g, keep_clear=()):
    """Navy ring around the coloured pixels (4-neighbours), except on keep_clear pixels (in frame
    coordinates)."""
    out = [r[:] for r in g]
    size, pad = len(g), pad_of(g)
    for y in range(size):
        for x in range(size):
            if g[y][x] != '.' or (x - pad, y - pad) in keep_clear:
                continue
            if any(0 <= y + dy < size and 0 <= x + dx < size and g[y + dy][x + dx] not in '.o'
                   for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y][x] = 'o'
    return out


def without(g, pixels):
    """g with the given pixels (frame coordinates) cleared (a hand gripping in front of a
    handle)."""
    out = [r[:] for r in g]
    pad = pad_of(g)
    for x, y in pixels:
        out[y + pad][x + pad] = '.'
    return out


def held_finish(f, g):
    """Frame.finish for a held canvas: lays it down for lying frames, turned about the frame's
    middle like the body (build_parts.lie_down), turns it for rolling frames like the body
    (build_parts.roll_turn, about the same point of the character's frame), and flips it for the
    west views (Frame.flip)."""
    if f.turn:
        pivot = (ROLL_PIVOT[0] + PAD, ROLL_PIVOT[1] + PAD)
        turned = roll_turn(g, f.turn, pivot)
        size = len(g)
        out = [['.'] * size for _ in range(size)]
        for y in range(size):
            if 0 <= y - f.turn_drop < size:
                out[y] = turned[y - f.turn_drop][:]
        return f.flip(out)
    if f.lie is None:
        return f.flip(g)
    size = len(g)
    turned = [[g[x][size - 1 - y] for x in range(size)] for y in range(size)]
    dx, dy = LIE_SHIFT[0], LIE_SHIFT[1] + f.lie
    out = [['.'] * size for _ in range(size)]
    for y in range(size):
        for x in range(size):
            if 0 <= y - dy < size and 0 <= x - dx < size:
                out[y][x] = turned[y - dy][x - dx]
    return f.flip(out)


# ------------------------------------------------------------------ worn armour

def leather_cap(f):
    """A leather skullcap over the top of the head with a tan band at the hairline."""
    head = f.head
    rows_used = [y for y in range(W) if any(ch != '.' for ch in head[y])]
    if not rows_used:
        return blank()
    top = rows_used[0]
    g = blank()
    for y in range(top, top + 5):
        for x in range(W):
            if head[y][x] == 'o':
                g[y][x] = 'o'
            elif head[y][x] != '.':
                g[y][x] = 'L'
    band = top + 5
    xs = [x for x in range(W) if head[band][x] != '.']
    if xs:
        for x in range(xs[0], xs[-1] + 1):
            g[band][x] = 'T'
        g[band][xs[0] - 1] = g[band][xs[-1] + 1] = 'o'
        for x in range(xs[0] - 1, xs[-1] + 2):
            put(g, x, band + 1, 'o')
    g = outline(g)
    # Hair that would stick out over the cap (spikes, a cowlick) is hidden: those pixels are
    # marked CLEAR, which the baker turns into "erase what's under here". Raised hands
    # (climbing) are never hidden.
    hands = {(x, y) for y in range(W) for x in range(W) if f.hands[y][x] != '.'}
    for style in HAIR_STYLES:
        hair = f.hair(style)
        for y in range(band):
            for x in range(W):
                if hair[y][x] != '.' and g[y][x] == '.' and (x, y) not in hands:
                    g[y][x] = CLEAR
    return g


# Torso labels the padded tunic covers (everything but the hands and the neck).
TUNIC_COVERS = "cuftqrvjPLby"


def padded_tunic(f):
    """A green padded tunic: long sleeves to the wrists, quilting stitches on the chest, the belt
    worn over it, and a hem one row below the shirt line."""
    lab = f.torso
    g = blank()
    for y in range(W):
        for x in range(W):
            ch = lab[y][x]
            if ch in "by":
                g[y][x] = 'E' if ch == 'b' else 'G'
            elif ch == 'L':
                g[y][x] = 'K'
            elif ch == 'c' and x % 3 == 0:
                g[y][x] = 'K'
            elif ch in TUNIC_COVERS:
                g[y][x] = 'C'
    g = outline_from(lab, lambda ch: ch in TUNIC_COVERS, g)
    # The hem: the shirt's bottom outline row becomes cloth where the core is above it, with a new
    # outline under it.
    for x in range(W):
        column = [y for y in range(W) if lab[y][x] == 'o']
        if not column:
            continue
        y = column[-1]
        if y > 0 and lab[y - 1][x] in "cu":
            g[y][x] = 'C'
            put(g, x, y + 1, 'o')
            for side in (-1, 1):
                if 0 <= x + side < W and g[y][x + side] == '.':
                    g[y][x + side] = 'o'
    return g


def cloth_trousers(f):
    """Blue cloth trousers over the legs, down to the top of the boot."""
    lab = f.legs
    g = blank()
    for y in range(W):
        for x in range(W):
            if lab[y][x] in "pC":
                g[y][x] = 'U'
    return outline_from(lab, lambda ch: ch in "pC", g)


def leather_boots(f):
    """Leather boots with a tan top over the cuff row."""
    lab = f.legs
    g = blank()
    for y in range(W):
        for x in range(W):
            if lab[y][x] == 'F':
                g[y][x] = 'L'
            elif lab[y][x] == 'C':
                g[y][x] = 'T'
    return outline_from(lab, lambda ch: ch in "FC", g)


def leather_gloves(f):
    """Leather gloves over the hands with a tan cuff on the wrist above."""
    g = blank()
    for piece in (f.torso, f.hands):
        for y in range(W):
            for x in range(W):
                if piece[y][x] == 'x':
                    g[y][x] = 'L'
                    if y > 0 and f.torso[y - 1][x] == 'f':
                        g[y - 1][x] = 'T'
    return g


# Where the bone amulet's pendant hangs, per view, before the body's bob: two pixels on the
# chest under the collar. The back views show nothing.
AMULET = {"s": ((15, 22), (16, 22)), "se": ((16, 22), (17, 22)), "e": ((19, 22),)}


def bone_amulet(f):
    """A small bone pendant on the chest."""
    g = blank()
    for x, y in AMULET.get(f.d, ()):
        put(g, x + f.lean, y + f.bob, 'N')
    return outline(g)

# ------------------------------------------------------------------ held weapons

# Direction a blade points from the hand: held (up and out, or forward and a little up in the side
# view), and the two frames of taking it out (pointing down, then straight out).
FRONT_BLADE = {"held": (0.707, -0.707), "out": (1.0, 0.0), "down": (0.707, 0.707)}
SIDE_BLADE = {"held": (0.894, -0.447), "out": (1.0, 0.0), "down": (0.707, 0.707)}


def blade(f, pose, length, metal, tip, glint=False):
    """A sword or dagger in the main hand: pommel, guard across the blade, blade, tip."""
    hand = grip(f, main_side(f))
    if hand is None:
        return canvas()
    gx, gy, out = hand
    dx, dy = (SIDE_BLADE if f.d == "e" else FRONT_BLADE)[pose]
    dx *= out
    g = canvas()
    # Guard: centred just past the fist, one pixel either side across the blade.
    cx, cy = gx + round(dx * 1.4), gy + round(dy * 1.4) - (1 if pose == "held" and f.d != "e" else 0)
    put(g, cx, cy, 'G')
    put(g, cx + round(-dy), cy + round(dx), 'G')
    put(g, cx - round(-dy), cy - round(dx), 'G')
    for t in range(1, length + 1):
        put(g, cx + round(dx * t), cy + round(dy * t), tip if t == length else metal)
    if glint:
        put(g, cx + round(dx * (length // 2)), cy + round(dy * (length // 2)), 'w')
    if f.d != "e":
        # Pommel under the fist, on the inner side.
        put(g, gx - out, gy + 1, 'G')
    hand_px = hand_pixels(f, main_side(f))
    return outline(without(g, hand_px), keep_clear=hand_px)


SHIELD_FRONT = [".SSSSS.",
                "SWWGWWS",
                "SWWGWWS",
                "SGGGGGS",
                "SWWGWWS",
                "SWWGWWS",
                ".SWGWS.",
                "..SSS.."]
SHIELD_SIDE_HEIGHTS = {"edge": 2, "half": 4, "held": 7}
SHIELD_BACK = [".SSSSS.",
               "SWWWWWS",
               "SWWWWWS",
               "SEEEEES",
               "SWWWWWS",
               "SWWWWWS",
               ".SWWWS.",
               "..SSS.."]


def stamp(g, pattern, left, top):
    for y, row in enumerate(pattern):
        for x, ch in enumerate(row):
            if ch != '.':
                put(g, left + x, top + y, ch)


def shield(f, pose, glint=False, front=SHIELD_FRONT, back=SHIELD_BACK, side=("W", "S"),
           side_heights=SHIELD_SIDE_HEIGHTS, edge="S", half=None):
    """A shield (by default the wooden one) on the off-hand arm. pose: 'held', or while taking it
    out 'edge' (seen edge-on, a thin bar) and 'half' (turning). Front views show its face over
    the hand; the back views its strap, with the hand in front; the side view only its rim
    sticking out past the chest (the arm holding it is behind the body). front/back: its
    patterns; side: the rim's two columns; side_heights: the rim's height per pose (0: none);
    edge: the letter of the edge-on bar; half: the turning pattern from the full one (default:
    its middle three columns). Also draws anything else held flat in the off hand (a book)."""
    g = canvas()
    if f.d == "e":
        lab = labels(f)
        y_mid = 23 + f.bob
        front = max((x for x in range(W) if lab[y_mid][x] != '.'), default=20)
        tall = side_heights[pose]
        if not tall:
            return canvas()
        top = y_mid - tall // 2 - 1
        for y in range(top, top + tall):
            put(g, front + 1, y, side[0])
            put(g, front + 2, y, side[1])
        if glint:
            put(g, front + 2, top + 1, 'w')
        silhouette = {(x, y) for y in range(W) for x in range(W) if lab[y][x] != '.'}
        return outline(g, keep_clear=silhouette)
    hand = grip(f, off_side(f))
    if hand is None:
        return canvas()
    gx, gy, _ = hand
    pattern = back if f.d in BACK_VIEWS else front
    if pose == "edge":
        pattern = [edge] * 6
    elif pose == "half":
        pattern = half(pattern) if half else [row[2:5] for row in pattern]
    width = len(pattern[0])
    left = gx - width // 2
    top = gy - 5 + (8 - len(pattern)) // 2
    stamp(g, pattern, left, top)
    if glint:
        put(g, gx, top + 3, 'w')
    if f.d in BACK_VIEWS:
        hand_px = hand_pixels(f, off_side(f))
        return outline(without(g, hand_px), keep_clear=hand_px)
    return outline(g)


def iron_sword(f, pose="held", glint=False):
    return blade(f, pose, 6, 'B', 'H', glint)


def rusty_dagger(f, pose="held", glint=False):
    return blade(f, pose, 3, 'R', 'r', glint)


def wooden_shield(f, pose="held", glint=False):
    return shield(f, pose, glint)


# ------------------------------------------------------------------ shared helpers for new gear

def head_box(f):
    """(top row, bottom row, {row: (first x, last x)}) of the head's silhouette, with its
    outline."""
    spans = {}
    for y in range(W):
        xs = [x for x in range(W) if f.head[y][x] != '.']
        if xs:
            spans[y] = (xs[0], xs[-1])
    if not spans:
        return None
    return min(spans), max(spans), spans


def clear_hair_above(f, g, row, also_head=False):
    """Marks CLEAR every pixel of any hair style (and with also_head, of the head itself) above
    row that g doesn't cover, so nothing pokes out past a helm. Raised hands are never hidden."""
    hands = {(x, y) for y in range(W) for x in range(W) if f.hands[y][x] != '.'}
    grids = [f.hair(style) for style in HAIR_STYLES] + ([f.head] if also_head else [])
    for grid in grids:
        for y in range(min(row, W)):
            for x in range(W):
                if grid[y][x] != '.' and g[y][x] == '.' and (x, y) not in hands:
                    g[y][x] = CLEAR
    return g


def eye_row(f):
    """The top row of the eyes in this frame (front-facing views), else None."""
    eyes = EYES.get(f.d) or []
    if not eyes:
        return None
    return eyes[0][1] + f.head_bob + HEAD_DROP


def add_hem(lab, g, cloth):
    """Lengthens a top by one row: the shirt's bottom outline row becomes cloth where the core is
    above it, with a new outline under it (the padded tunic's hem)."""
    for x in range(W):
        column = [y for y in range(W) if lab[y][x] == 'o']
        if not column:
            continue
        y = column[-1]
        if y > 0 and lab[y - 1][x] in "cu":
            g[y][x] = cloth
            put(g, x, y + 1, 'o')
            for side in (-1, 1):
                if 0 <= x + side < W and g[y][x + side] == '.':
                    g[y][x + side] = 'o'
    return g


def cover_torso(f, mapping, covers=TUNIC_COVERS, hem=None):
    """A top drawn over the torso labels: mapping turns each label into a material letter (or a
    function (x, y) -> letter), labels not in covers are left out, then the outline and, if hem
    is a material, a hem one row longer."""
    lab = f.torso
    g = blank()
    for y in range(W):
        for x in range(W):
            ch = lab[y][x]
            if ch in covers and ch in mapping:
                m = mapping[ch]
                g[y][x] = m(x, y) if callable(m) else m
    g = outline_from(lab, lambda ch: ch in covers, g)
    if hem:
        g = add_hem(lab, g, hem)
    return g

# ------------------------------------------------------------------ helmets

def wizard_hat(f):
    """A tall purple cone with a gold band and a wide brim; the tip flops toward the back."""
    box = head_box(f)
    if box is None:
        return blank()
    top, _, spans = box
    brim = top + 3
    x0, x1 = spans[brim]
    centre = (x0 + x1) / 2
    lean = {"s": 1, "se": -1, "e": -1, "ne": -1, "n": 1}[f.d]
    g = blank()
    height = brim - 1 - max(0, top - 8)
    half0 = (x1 - x0) / 2 - 2
    for i in range(height):
        y = brim - 1 - i
        k = i / max(1, height - 1)
        half = half0 * (1 - k) ** 0.8
        cx = centre + lean * 3 * k * k
        for x in range(int(cx - half + 0.5), int(cx + half + 0.5) + 1):
            put(g, x, y, 'G' if i == 0 else 'P')
    for x in range(x0 - 1, x1 + 2):
        put(g, x, brim, 'P')
    g = outline(g)
    return clear_hair_above(f, g, brim + 1, also_head=True)


def warrior_helmet(f):
    """A steel helm: a dome down to the brow with a dark rim, cheek guards, a nose guard in the
    front views, and a neck guard behind."""
    box = head_box(f)
    if box is None:
        return blank()
    top, bottom, spans = box
    band = top + 5
    g = blank()
    for y in range(top, band):
        for x in range(W):
            if f.head[y][x] == 'o':
                g[y][x] = 'o'
            elif f.head[y][x] != '.':
                g[y][x] = 'S'
    # A highlight on the upper left of the dome.
    hx = spans[top + 1][0] + 2
    put(g, hx, top + 1, 'H'); put(g, hx + 1, top + 1, 'H'); put(g, hx - 1, top + 2, 'H')
    x0, x1 = spans[band]
    for x in range(x0, x1 + 1):
        g[band][x] = 'D'
    g[band][x0 - 1] = g[band][x1 + 1] = 'o'
    guard = range(band + 1, min(bottom - 1, band + 4))
    if f.d in ("n", "ne"):
        guard = range(band + 1, bottom - 1)
        # From behind: the helm covers the back of the head down to the nape.
        for y in guard:
            a, b = spans[y]
            for x in range(a + 1, b):
                g[y][x] = 'S'
    elif f.d == "e":
        for y in guard:
            a, _ = spans[y]
            for x in range(a + 1, 14 + f.lean):
                g[y][x] = 'S'
    else:
        for y in guard:
            a, b = spans[y]
            for x in (a + 1, a + 2, b - 2, b - 1):
                g[y][x] = 'S'
        nose = {"s": 15, "se": 17}[f.d] + f.lean
        for y in range(band + 1, band + 4):
            g[y][nose] = 'D'
            if f.d == "s":
                g[y][nose + 1] = 'D'
    g = outline(g)
    return clear_hair_above(f, g, band + 1)


def archer_cloak(f):
    """A green hood over the head (the face shows in the front views) and a cloak over the
    shoulders, hanging down the back, held by a gold clasp."""
    box = head_box(f)
    if box is None:
        return blank()
    top, bottom, spans = box
    face_from = eye_row(f)
    face_from = None if face_from is None else face_from - 2
    g = blank()
    face = set()
    for y in range(top, bottom + 1):
        a, b = spans[y]
        for x in range(a, b + 1):
            ch = f.head[y][x]
            if ch == '.':
                continue
            if ch == 'o':
                g[y][x] = 'o'
                continue
            is_face = face_from is not None and y >= face_from and ch in "skm" and (
                x >= 14 + f.lean if f.d == "e" else a + 2 <= x <= b - 2)
            if is_face:
                face.add((x, y))
            else:
                g[y][x] = 'F'
    # The inside of the hood shows as a darker rim round the face.
    for x, y in face:
        for ny, nx in n4(y, x):
            if g[ny][nx] == 'F':
                g[ny][nx] = 'f'
    # The hood shades the top of the face: its first row dark, the next lighter at the sides.
    if face:
        first = min(y for _, y in face)
        for x, y in face:
            if y == first:
                g[y][x] = 'z'
            elif y == first + 1:
                row = [fx for fx, fy in face if fy == y]
                if x in (min(row), max(row)):
                    g[y][x] = '~'
    # The hood stands one pixel proud of the head over the top and back, with a point behind.
    hood = [r[:] for r in g]
    for y in range(top, bottom - 2):
        for x in range(W):
            if g[y][x] == 'o':
                inside = [(nx, ny) for ny, nx in n4(y, x) if g[ny][nx] == 'F']
                if inside:
                    hood[y][x] = 'F'
    g = hood
    if f.d == "e":
        a, _ = spans[top + 3]
        put(g, a - 1, top + 3, 'F'); put(g, a - 2, top + 4, 'F')
    # The cloak: over the shoulders in front, down the whole back from behind.
    lab = f.torso
    if f.d in ("n", "ne"):
        covers = "cuftqrvjPLbyn"
    elif f.d == "e":
        covers = None
    else:
        covers = "utqrn"
    for y in range(W):
        for x in range(W):
            ch = lab[y][x]
            if ch in '.ox':
                continue
            if covers is None:
                if x <= 13 + f.lean or ch in "tn":
                    g[y][x] = 'F'
            elif ch in covers:
                g[y][x] = 'F'
    if f.d in ("s", "se"):
        neck = [(x, y) for y in range(W) for x in range(W) if lab[y][x] in "n"]
        if neck:
            cx = sum(p[0] for p in neck) // len(neck)
            cy = max(p[1] for p in neck)
            put(g, cx, cy, 'G')
    g = outline(g, keep_clear=face)
    if f.d in ("n", "ne"):
        g = add_hem(lab, g, 'F')
    return clear_hair_above(f, g, (bottom - 1) if face_from is None else face_from)

# ------------------------------------------------------------------ chest

def wizard_robe(f):
    """A purple robe with long sleeves, a gold trim down the front and at the collar, a gold sash
    with a blue gem, and a hem one row longer."""
    return cover_torso(f, {**{ch: 'P' for ch in "cuftPLv"}, 'j': 'G', 'q': 'G', 'r': 'G',
                           'b': 'G', 'y': 'J'}, hem='P')


def leather_jerkin(f):
    """A sleeveless leather jerkin over the shirt, laced up the front, the belt over it."""
    covers = "cutqrvjPLby"
    return cover_torso(f, {**{ch: 'L' for ch in "cutqrvP"}, 'L': 'E', 'j': 'T',
                           'b': 'E', 'y': 'G'}, covers=covers, hem='L')


def platebody(f):
    """A steel breastplate with pauldrons and vambraces: a bright ridge down the middle, dark
    rims between the plates, the belt over it."""
    def shoulder(x, y):
        return 'H' if y > 0 and f.torso[y - 1][x] in '.o' else 'S'
    return cover_torso(f, {'c': 'S', 'P': 'S', 'v': 'S', 'q': 'D', 'r': 'D', 't': 'S',
                           'u': shoulder, 'f': 'S', 'j': 'H', 'L': 'D', 'b': 'E', 'y': 'G'},
                       hem='D')


def chainmail(f):
    """A long-sleeved mail shirt of light and dark links, the belt over it."""
    def links(x, y):
        return 'Q' if (x + y) % 2 else 'q'
    return cover_torso(f, {**{ch: links for ch in "cuftPvjt"}, 'L': 'q', 'q': 'D', 'r': 'D',
                           'b': 'E', 'y': 'G'}, hem='q')

# ------------------------------------------------------------------ legs

def platelegs(f):
    """Steel greaves over the legs, with a highlight down the front edge. (The legs are only a
    row or two tall at this size, so they stay plain and bright to read.)"""
    lab = f.legs
    g = blank()
    for y in range(W):
        for x in range(W):
            if lab[y][x] in "pC":
                g[y][x] = 'H' if x == 0 or lab[y][x - 1] not in "pC" else 'S'
    return outline_from(lab, lambda ch: ch in "pC", g)


def leather_pants(f):
    """Tan leather trousers with a dark leather turn-up at the top of the boot (tan, so they
    stand out against brown boots)."""
    lab = f.legs
    g = blank()
    for y in range(W):
        for x in range(W):
            if lab[y][x] == 'p':
                g[y][x] = 'T'
            elif lab[y][x] == 'C':
                g[y][x] = 'L'
    return outline_from(lab, lambda ch: ch in "pC", g)


# Robe skirt: columns of its waist per view (like the skirt part, build_parts.py skirt()).
ROBE_WAIST = {"s": (9, 22), "n": (9, 22), "se": (9, 21), "ne": (9, 21), "e": (11, 20)}


def robe_skirt(f):
    """A long purple skirt from the hips to the ground, flaring out, with a gold hem. It covers
    the feet (drawn over the footwear, ItemData.covers_feet), but its hem follows them: it
    reaches the ground over each foot, rises a row between and beside them, and lifts with a
    lifted foot, so the feet are seen moving under it."""
    x0, x1 = ROBE_WAIST[f.d]
    top = 27 + f.bob
    feet = {}
    for x in range(W):
        rows = [y for y in range(W) if f.legs[y][x] not in '.o']
        if rows:
            feet[x] = max(rows)
    lo = min([x0 - 1 + f.lean] + list(feet))
    hi = max([x1 + 1 + f.lean] + list(feet))
    floor = top + 1
    bottom = {}
    for x in range(lo, hi + 1):
        if x in feet:
            bottom[x] = feet[x]
        else:
            near = [feet[n] for n in (x - 1, x + 1, x - 2, x + 2) if n in feet]
            bottom[x] = max(near) - 1 if near else floor
        bottom[x] = max(bottom[x], floor)
    g = blank()
    for x, y1 in bottom.items():
        for y in range(top, y1):
            put(g, x, y, 'P')
        put(g, x, y1, 'G')
    return outline(g)

# ------------------------------------------------------------------ held weapons

# Direction a blade points from the hand: held (up and out, or forward and a little up in the side
# view), and the two frames of taking it out (pointing down, then straight out).
FRONT_BLADE = {"held": (0.707, -0.707), "out": (1.0, 0.0), "down": (0.707, 0.707)}
SIDE_BLADE = {"held": (0.894, -0.447), "out": (1.0, 0.0), "down": (0.707, 0.707)}


def blade(f, pose, length, metal, tip, glint=False):
    """A sword or dagger in the main hand: pommel, guard across the blade, blade, tip."""
    hand = grip(f, main_side(f))
    if hand is None:
        return canvas()
    gx, gy, out = hand
    dx, dy = (SIDE_BLADE if f.d == "e" else FRONT_BLADE)[pose]
    dx *= out
    g = canvas()
    # Guard: centred just past the fist, one pixel either side across the blade.
    cx, cy = gx + round(dx * 1.4), gy + round(dy * 1.4) - (1 if pose == "held" and f.d != "e" else 0)
    put(g, cx, cy, 'G')
    put(g, cx + round(-dy), cy + round(dx), 'G')
    put(g, cx - round(-dy), cy - round(dx), 'G')
    for t in range(1, length + 1):
        put(g, cx + round(dx * t), cy + round(dy * t), tip if t == length else metal)
    if glint:
        put(g, cx + round(dx * (length // 2)), cy + round(dy * (length // 2)), 'w')
    if f.d != "e":
        # Pommel under the fist, on the inner side.
        put(g, gx - out, gy + 1, 'G')
    hand_px = hand_pixels(f, main_side(f))
    return outline(without(g, hand_px), keep_clear=hand_px)


SHIELD_FRONT = [".SSSSS.",
                "SWWGWWS",
                "SWWGWWS",
                "SGGGGGS",
                "SWWGWWS",
                "SWWGWWS",
                ".SWGWS.",
                "..SSS.."]
SHIELD_SIDE_HEIGHTS = {"edge": 2, "half": 4, "held": 7}
SHIELD_BACK = [".SSSSS.",
               "SWWWWWS",
               "SWWWWWS",
               "SEEEEES",
               "SWWWWWS",
               "SWWWWWS",
               ".SWWWS.",
               "..SSS.."]


def stamp(g, pattern, left, top):
    for y, row in enumerate(pattern):
        for x, ch in enumerate(row):
            if ch != '.':
                put(g, left + x, top + y, ch)


def shield(f, pose, glint=False, front=SHIELD_FRONT, back=SHIELD_BACK, side=("W", "S"),
           side_heights=SHIELD_SIDE_HEIGHTS, edge="S", half=None):
    """A shield (by default the wooden one) on the off-hand arm. pose: 'held', or while taking it
    out 'edge' (seen edge-on, a thin bar) and 'half' (turning). Front views show its face over
    the hand; the back views its strap, with the hand in front; the side view only its rim
    sticking out past the chest (the arm holding it is behind the body). front/back: its
    patterns; side: the rim's two columns; side_heights: the rim's height per pose (0: none);
    edge: the letter of the edge-on bar; half: the turning pattern from the full one (default:
    its middle three columns). Also draws anything else held flat in the off hand (a book)."""
    g = canvas()
    if f.d == "e":
        lab = labels(f)
        y_mid = 23 + f.bob
        front = max((x for x in range(W) if lab[y_mid][x] != '.'), default=20)
        tall = side_heights[pose]
        if not tall:
            return canvas()
        top = y_mid - tall // 2 - 1
        for y in range(top, top + tall):
            put(g, front + 1, y, side[0])
            put(g, front + 2, y, side[1])
        if glint:
            put(g, front + 2, top + 1, 'w')
        silhouette = {(x, y) for y in range(W) for x in range(W) if lab[y][x] != '.'}
        return outline(g, keep_clear=silhouette)
    hand = grip(f, off_side(f))
    if hand is None:
        return canvas()
    gx, gy, _ = hand
    pattern = back if f.d in BACK_VIEWS else front
    if pose == "edge":
        pattern = [edge] * 6
    elif pose == "half":
        pattern = half(pattern) if half else [row[2:5] for row in pattern]
    width = len(pattern[0])
    left = gx - width // 2
    top = gy - 5 + (8 - len(pattern)) // 2
    stamp(g, pattern, left, top)
    if glint:
        put(g, gx, top + 3, 'w')
    if f.d in BACK_VIEWS:
        hand_px = hand_pixels(f, off_side(f))
        return outline(without(g, hand_px), keep_clear=hand_px)
    return outline(g)


def iron_sword(f, pose="held", glint=False):
    return blade(f, pose, 6, 'B', 'H', glint)


def rusty_dagger(f, pose="held", glint=False):
    return blade(f, pose, 3, 'R', 'r', glint)


def wooden_shield(f, pose="held", glint=False):
    return shield(f, pose, glint)


# ------------------------------------------------------------------ shared helpers for new gear

def head_box(f):
    """(top row, bottom row, {row: (first x, last x)}) of the head's silhouette, with its
    outline."""
    spans = {}
    for y in range(W):
        xs = [x for x in range(W) if f.head[y][x] != '.']
        if xs:
            spans[y] = (xs[0], xs[-1])
    if not spans:
        return None
    return min(spans), max(spans), spans


def clear_hair_above(f, g, row, also_head=False):
    """Marks CLEAR every pixel of any hair style (and with also_head, of the head itself) above
    row that g doesn't cover, so nothing pokes out past a helm. Raised hands are never hidden."""
    hands = {(x, y) for y in range(W) for x in range(W) if f.hands[y][x] != '.'}
    grids = [f.hair(style) for style in HAIR_STYLES] + ([f.head] if also_head else [])
    for grid in grids:
        for y in range(min(row, W)):
            for x in range(W):
                if grid[y][x] != '.' and g[y][x] == '.' and (x, y) not in hands:
                    g[y][x] = CLEAR
    return g


def eye_row(f):
    """The top row of the eyes in this frame (front-facing views), else None."""
    eyes = EYES.get(f.d) or []
    if not eyes:
        return None
    return eyes[0][1] + f.head_bob + HEAD_DROP


def add_hem(lab, g, cloth):
    """Lengthens a top by one row: the shirt's bottom outline row becomes cloth where the core is
    above it, with a new outline under it (the padded tunic's hem)."""
    for x in range(W):
        column = [y for y in range(W) if lab[y][x] == 'o']
        if not column:
            continue
        y = column[-1]
        if y > 0 and lab[y - 1][x] in "cu":
            g[y][x] = cloth
            put(g, x, y + 1, 'o')
            for side in (-1, 1):
                if 0 <= x + side < W and g[y][x + side] == '.':
                    g[y][x + side] = 'o'
    return g


def cover_torso(f, mapping, covers=TUNIC_COVERS, hem=None):
    """A top drawn over the torso labels: mapping turns each label into a material letter (or a
    function (x, y) -> letter), labels not in covers are left out, then the outline and, if hem
    is a material, a hem one row longer."""
    lab = f.torso
    g = blank()
    for y in range(W):
        for x in range(W):
            ch = lab[y][x]
            if ch in covers and ch in mapping:
                m = mapping[ch]
                g[y][x] = m(x, y) if callable(m) else m
    g = outline_from(lab, lambda ch: ch in covers, g)
    if hem:
        g = add_hem(lab, g, hem)
    return g

# ------------------------------------------------------------------ helmets

def wizard_hat(f):
    """A tall purple cone with a gold band and a wide brim; the tip flops toward the back."""
    box = head_box(f)
    if box is None:
        return blank()
    top, _, spans = box
    brim = top + 3
    x0, x1 = spans[brim]
    centre = (x0 + x1) / 2
    lean = {"s": 1, "se": -1, "e": -1, "ne": -1, "n": 1}[f.d]
    g = blank()
    height = brim - 1 - max(0, top - 8)
    half0 = (x1 - x0) / 2 - 2
    for i in range(height):
        y = brim - 1 - i
        k = i / max(1, height - 1)
        half = half0 * (1 - k) ** 0.8
        cx = centre + lean * 3 * k * k
        for x in range(int(cx - half + 0.5), int(cx + half + 0.5) + 1):
            put(g, x, y, 'G' if i == 0 else 'P')
    for x in range(x0 - 1, x1 + 2):
        put(g, x, brim, 'P')
    g = outline(g)
    return clear_hair_above(f, g, brim + 1, also_head=True)


def warrior_helmet(f):
    """A steel helm: a dome down to the brow with a dark rim, cheek guards, a nose guard in the
    front views, and a neck guard behind."""
    box = head_box(f)
    if box is None:
        return blank()
    top, bottom, spans = box
    band = top + 5
    g = blank()
    for y in range(top, band):
        for x in range(W):
            if f.head[y][x] == 'o':
                g[y][x] = 'o'
            elif f.head[y][x] != '.':
                g[y][x] = 'S'
    # A highlight on the upper left of the dome.
    hx = spans[top + 1][0] + 2
    put(g, hx, top + 1, 'H'); put(g, hx + 1, top + 1, 'H'); put(g, hx - 1, top + 2, 'H')
    x0, x1 = spans[band]
    for x in range(x0, x1 + 1):
        g[band][x] = 'D'
    g[band][x0 - 1] = g[band][x1 + 1] = 'o'
    guard = range(band + 1, min(bottom - 1, band + 4))
    if f.d in ("n", "ne"):
        guard = range(band + 1, bottom - 1)
        # From behind: the helm covers the back of the head down to the nape.
        for y in guard:
            a, b = spans[y]
            for x in range(a + 1, b):
                g[y][x] = 'S'
    elif f.d == "e":
        for y in guard:
            a, _ = spans[y]
            for x in range(a + 1, 14 + f.lean):
                g[y][x] = 'S'
    else:
        for y in guard:
            a, b = spans[y]
            for x in (a + 1, a + 2, b - 2, b - 1):
                g[y][x] = 'S'
        nose = {"s": 15, "se": 17}[f.d] + f.lean
        for y in range(band + 1, band + 4):
            g[y][nose] = 'D'
            if f.d == "s":
                g[y][nose + 1] = 'D'
    g = outline(g)
    return clear_hair_above(f, g, band + 1)


def archer_cloak(f):
    """A green hood over the head (the face shows in the front views) and a cloak over the
    shoulders, hanging down the back, held by a gold clasp."""
    box = head_box(f)
    if box is None:
        return blank()
    top, bottom, spans = box
    face_from = eye_row(f)
    face_from = None if face_from is None else face_from - 2
    g = blank()
    face = set()
    for y in range(top, bottom + 1):
        a, b = spans[y]
        for x in range(a, b + 1):
            ch = f.head[y][x]
            if ch == '.':
                continue
            if ch == 'o':
                g[y][x] = 'o'
                continue
            is_face = face_from is not None and y >= face_from and ch in "skm" and (
                x >= 14 + f.lean if f.d == "e" else a + 2 <= x <= b - 2)
            if is_face:
                face.add((x, y))
            else:
                g[y][x] = 'F'
    # The inside of the hood shows as a darker rim round the face.
    for x, y in face:
        for ny, nx in n4(y, x):
            if g[ny][nx] == 'F':
                g[ny][nx] = 'f'
    # The hood shades the top of the face: its first row dark, the next lighter at the sides.
    if face:
        first = min(y for _, y in face)
        for x, y in face:
            if y == first:
                g[y][x] = 'z'
            elif y == first + 1:
                row = [fx for fx, fy in face if fy == y]
                if x in (min(row), max(row)):
                    g[y][x] = '~'
    # The hood stands one pixel proud of the head over the top and back, with a point behind.
    hood = [r[:] for r in g]
    for y in range(top, bottom - 2):
        for x in range(W):
            if g[y][x] == 'o':
                inside = [(nx, ny) for ny, nx in n4(y, x) if g[ny][nx] == 'F']
                if inside:
                    hood[y][x] = 'F'
    g = hood
    if f.d == "e":
        a, _ = spans[top + 3]
        put(g, a - 1, top + 3, 'F'); put(g, a - 2, top + 4, 'F')
    # The cloak: over the shoulders in front, down the whole back from behind.
    lab = f.torso
    if f.d in ("n", "ne"):
        covers = "cuftqrvjPLbyn"
    elif f.d == "e":
        covers = None
    else:
        covers = "utqrn"
    for y in range(W):
        for x in range(W):
            ch = lab[y][x]
            if ch in '.ox':
                continue
            if covers is None:
                if x <= 13 + f.lean or ch in "tn":
                    g[y][x] = 'F'
            elif ch in covers:
                g[y][x] = 'F'
    if f.d in ("s", "se"):
        neck = [(x, y) for y in range(W) for x in range(W) if lab[y][x] in "n"]
        if neck:
            cx = sum(p[0] for p in neck) // len(neck)
            cy = max(p[1] for p in neck)
            put(g, cx, cy, 'G')
    g = outline(g, keep_clear=face)
    if f.d in ("n", "ne"):
        g = add_hem(lab, g, 'F')
    return clear_hair_above(f, g, (bottom - 1) if face_from is None else face_from)

# ------------------------------------------------------------------ chest

def wizard_robe(f):
    """A purple robe with long sleeves, a gold trim down the front and at the collar, a gold sash
    with a blue gem, and a hem one row longer."""
    return cover_torso(f, {**{ch: 'P' for ch in "cuftPLv"}, 'j': 'G', 'q': 'G', 'r': 'G',
                           'b': 'G', 'y': 'J'}, hem='P')


def leather_jerkin(f):
    """A sleeveless leather jerkin over the shirt, laced up the front, the belt over it."""
    covers = "cutqrvjPLby"
    return cover_torso(f, {**{ch: 'L' for ch in "cutqrvP"}, 'L': 'E', 'j': 'T',
                           'b': 'E', 'y': 'G'}, covers=covers, hem='L')


def platebody(f):
    """A steel breastplate with pauldrons and vambraces: a bright ridge down the middle, dark
    rims between the plates, the belt over it."""
    def shoulder(x, y):
        return 'H' if y > 0 and f.torso[y - 1][x] in '.o' else 'S'
    return cover_torso(f, {'c': 'S', 'P': 'S', 'v': 'S', 'q': 'D', 'r': 'D', 't': 'S',
                           'u': shoulder, 'f': 'S', 'j': 'H', 'L': 'D', 'b': 'E', 'y': 'G'},
                       hem='D')


def chainmail(f):
    """A long-sleeved mail shirt of light and dark links, the belt over it."""
    def links(x, y):
        return 'Q' if (x + y) % 2 else 'q'
    return cover_torso(f, {**{ch: links for ch in "cuftPvjt"}, 'L': 'q', 'q': 'D', 'r': 'D',
                           'b': 'E', 'y': 'G'}, hem='q')

# ------------------------------------------------------------------ legs

def platelegs(f):
    """Steel greaves over the legs, with a highlight down the front edge. (The legs are only a
    row or two tall at this size, so they stay plain and bright to read.)"""
    lab = f.legs
    g = blank()
    for y in range(W):
        for x in range(W):
            if lab[y][x] in "pC":
                g[y][x] = 'H' if x == 0 or lab[y][x - 1] not in "pC" else 'S'
    return outline_from(lab, lambda ch: ch in "pC", g)


def leather_pants(f):
    """Tan leather trousers with a dark leather turn-up at the top of the boot (tan, so they
    stand out against brown boots)."""
    lab = f.legs
    g = blank()
    for y in range(W):
        for x in range(W):
            if lab[y][x] == 'p':
                g[y][x] = 'T'
            elif lab[y][x] == 'C':
                g[y][x] = 'L'
    return outline_from(lab, lambda ch: ch in "pC", g)


# Robe skirt: columns of its waist per view (like the skirt part, build_parts.py skirt()).
ROBE_WAIST = {"s": (9, 22), "n": (9, 22), "se": (9, 21), "ne": (9, 21), "e": (11, 20)}


def robe_skirt(f):
    """A long purple skirt from the hips to the ankles, flaring out, with a gold hem; the feet
    show under it."""
    x0, x1 = ROBE_WAIST[f.d]
    g = blank()
    for x in range(x0, x1 + 1):
        g[27][x] = 'P'
    for x in range(x0 - 1, x1 + 2):
        g[28][x] = 'P'
        g[29][x] = 'G'
    g = outline(shift(g, dx=f.lean, dy=f.bob))
    return g

# ------------------------------------------------------------------ held weapons (new set)

# How a weapon points from the hand, as a step per pixel along it (the larger part is 1), for
# held (in hand), and the draw frames out (straight out) and down (pointing down at the side).
# Swung weapons are held up and out; long ones (spears, staves, polearms) upright, leaning
# outward so they clear the head. In the side view everything is held forward and a little up.
SWUNG = {"held": (1, -1), "out": (1, 0), "down": (1, 1)}
UPRIGHT = {"held": (0.5, -1), "out": (1, 0), "down": (1, 1)}
SIDE_HELD = {"held": (1, -0.5), "out": (1, 0), "down": (1, 1)}
# Two-handed weapons, held in both hands (Frame grip), each its own way: "held" in the front and
# back views, "held_side" in the side view (a negative x points across the body). Taking them
# out ("down", "out") is the same as a sword.
TWO_HANDED_POSES = {
    # tip high, beside the head, ready to swing
    "greatsword": {"held": (1, -1), "held_side": (1, -1)},
    # the greatspear levelled outward, point a little up, ready to thrust
    "greatspear": {"held": (1, -0.5), "held_side": (1, -0.5)},
    # upright at the side, butt down
    "polearm": {"held": (0.5, -1), "held_side": (0.5, -1)},
    # a quarterstaff held up in front, nearly upright, its head above the shoulder; leaning
    # forward in the side view
    "staff": {"held": (0.25, -1), "held_side": (0.5, -1)},
    # heavy heads held low, pointing out and down
    "greatclub": {"held": (1, 0.5), "held_side": (1, 0.5)},
    "greatmace": {"held": (1, 0.5), "held_side": (1, 0.5)},
}
TWO_HANDED_POSES = {k: {**SWUNG, **v} for k, v in TWO_HANDED_POSES.items()}
# Items held in both hands: their held frames use the two-handed grip (build_parts.Frame grip),
# and so does the character under them (the _grip part and gear sheets). Must match the
# items' is_two_handed in data/items/.
TWO_HANDED = (*TWO_HANDED_POSES, "bow")


def rnd(v):
    return int(math.floor(v + 0.5))


def line_weapon(f, pose, spec, side, glint=False, poses=SWUNG):
    """Draws a weapon from its upright pattern. spec: (rows, grip row, glint row). rows go from
    the tip down to the butt, all the same width and centred on the shaft; a row starting with
    '-' (a cross-guard) is laid across the weapon instead of along it. The grip row sits in the
    fist. Columns right of the centre face away from the body (an axe blade, a bow's back).
    side: main_side or off_side."""
    hand_side = side(f)
    if hand_side is None:
        return canvas()
    hand = grip(f, hand_side)
    if hand is None:
        return canvas()
    gx, gy, out = hand
    ax, ay = poses.get(pose + "_side", SIDE_HELD[pose]) if f.d == "e" else poses[pose]
    ax *= out
    across = (out, 0) if abs(ay) >= abs(ax) else (0, 1)
    perp = (-ay / max(abs(ax), abs(ay)), ax / max(abs(ax), abs(ay)))
    if perp[0] * out < 0 or (perp[0] == 0 and perp[1] < 0):
        perp = (-perp[0], -perp[1])
    rows, grip_row, glint_row = spec
    g = canvas()
    for i in reversed(range(len(rows))):
        row = rows[i]
        is_guard = row.startswith('-')
        if is_guard:
            row = row[1:]
        t = grip_row - i
        cx, cy = gx + rnd(ax * t), gy + rnd(ay * t)
        mid = len(row) // 2
        for j, ch in enumerate(row):
            if ch == '.':
                continue
            u = j - mid
            if is_guard:
                put(g, cx + rnd(perp[0] * u), cy + rnd(perp[1] * u), ch)
            else:
                put(g, cx + across[0] * u, cy + across[1] * u, ch)
        if glint and i == glint_row:
            put(g, cx, cy, 'w')
    hand_px = hand_pixels(f, hand_side)
    return outline(without(g, hand_px), keep_clear=hand_px)


# Upright patterns: (rows from the tip down, the row in the fist, the row that glints).
WEAPONS = {
    "dagger": (["H", "B", "B", "-GGG", "E", "G"], 4, 1),
    "shortsword": (["H", "B", "B", "B", "B", "-GGG", "E", "G"], 6, 2),
    "longsword": (["H", "B", "B", "B", "B", "B", "B", "-GGG", "E", "E", "G"], 8, 3),
    "greatsword": ([".H.", "HB.", "HB.", "HB.", "HB.", "HB.", "HB.", "HB.", "HB.", "-GGGGG",
                    ".E.", ".E.", ".E.", ".G."], 12, 4),
    "spear": ([".H.", "BHB", ".B.", ".E.", ".W.", ".W.", ".W.", ".W.", ".W.", ".W.", ".W.",
               ".W.", ".W.", ".W."], 11, 1),
    "greatspear": ([".H.", "BHB", "BHB", "BHB", ".B.", "-GGG", ".W.", ".W.", ".W.", ".W.", ".W.",
                    ".W.", ".W.", ".W.", ".W.", ".W.", ".W."], 14, 2),
    "club": ([".W.", "WWW", "WWW", ".W.", ".W.", ".E.", ".W."], 5, 1),
    # A thick, knobbly head (5 wide, so it reads from the front and back too), studded.
    "greatclub": (["..W..", ".WWW.", "WWWSW", "WSWWW", "WWWWW", ".WSW.", "..W..", "..W..", "..W..",
                   "..E..", "..E..", "..W.."], 10, 1),
    "mace": ([".H.", "HSS", ".S.", ".W.", ".W.", ".E.", ".G."], 5, 0),
    "greatmace": (["..H..", ".SSS.", "HSSSS", ".SSS.", "..S..", "..W..", "..W..", "..W..",
                   "..W..", "..E..", "..E..", "..G.."], 10, 0),
    # Gnarled: twisted wood curling up round the stone like claws, a knot or two down the shaft.
    "staff": (["W...W", "WWJWW", ".WJL.", "..W..", ".LW..", "..W..", "..W..", "..W..", "..L..",
               "..W..", "..W..", "..W..", "..W..", "..W..", "..W..", "..W.."], 13, 1),
    "wand": (["J", "W", "W", "W", "E"], 4, 0),
    "polearm": (["..H..", "..B..", ".BWBH", "..WBH", "..WB.", "..W..", "..W..", "..W..", "..W..",
                 "..W..", "..W..", "..W..", "..W..", "..W..", "..W..", "..W.."], 13, 3),
    "throwing_dagger": (["H", "B", "-GG", "E"], 3, 1),
    "bow_line": (["Z", "W", "W", "W", "W", "W", "W", "W", "W", "W", "Z"], 5, 2),
}
# Weapons held upright (UPRIGHT) rather than swung up and out (SWUNG).
UPRIGHT_WEAPONS = ("spear", "greatspear", "staff", "polearm")


def weapon(name, side=main_side):
    """The drawing function of a weapon in WEAPONS, in the main hand or (side=off_side) the off
    hand."""
    poses = TWO_HANDED_POSES.get(name, UPRIGHT if name in UPRIGHT_WEAPONS else SWUNG)

    def draw(f, pose="held", glint=False):
        return line_weapon(f, pose, WEAPONS[name], side, glint, poses)
    return draw


def throwing_daggers(f, pose="held", glint=False):
    """Two small knives fanned out in the hand."""
    first = line_weapon(f, pose, WEAPONS["throwing_dagger"], main_side, glint)
    fanned = {"held": "out", "out": "down", "down": "down"}[pose]
    second = line_weapon(f, fanned, WEAPONS["throwing_dagger"], main_side)
    return [[a if a not in '.o' else (b if b != '.' else a) for a, b in zip(ra, rb)]
            for ra, rb in zip(first, second)]


# The bow held at the side: (rows from the hand, outward offset) for the wood, top to bottom.
# In the front and back views its grip runs through the fist and its limbs curve outward to the
# tips, with the string straight between them on the outside (it reads as a bow better than
# the edge-on view would); in the side view it's seen whole, its back forward.
BOW_FRONT = [(-8, 2), (-7, 1), (-6, 1), (-5, 0), (-4, 0), (-3, 0), (-2, 0), (-1, 0), (0, 0),
             (1, 0), (2, 1), (3, 1), (4, 2)]
BOW_SIDE = [(-8, -1), (-7, 0), (-6, 1), (-5, 1), (-4, 2), (-3, 2), (-2, 2), (-1, 2), (0, 2),
            (1, 2), (2, 1), (3, 1), (4, 0)]


def draw_line(g, start, end, ch, lab=None):
    """Puts ch on the pixels from start to end (frame coordinates), skipping pixels where the
    character's labels lab show (so a string passes behind the head)."""
    (x0, y0), (x1, y1) = start, end
    steps = max(abs(x1 - x0), abs(y1 - y0), 1)
    for i in range(steps + 1):
        x, y = x0 + rnd((x1 - x0) * i / steps), y0 + rnd((y1 - y0) * i / steps)
        if lab is not None and 0 <= x < W and 0 <= y < W and lab[y][x] != '.':
            continue
        if get(g, x, y) == '.':
            put(g, x, y, ch)


def bow(f, pose="held", glint=False):
    """A wooden bow. Held: upright in the hand, its tips curving (the string shows in the side
    view, where the bow is seen from the side). "aim": drawn, the string pulled back to a nocked
    arrow (BOW_POSES); "loose": just shot, the string straight again. Taking it out: a straight
    bar pointing down, then out."""
    if pose not in ("held", "aim", "loose"):
        return line_weapon(f, pose, WEAPONS["bow_line"], main_side, glint)
    hand_side = main_side(f)
    hand = grip(f, hand_side)
    if hand is None:
        return canvas()
    gx, gy, out = hand
    g = canvas()
    lab = labels(f)
    if f.d == "e":
        shape = BOW_SIDE
        string_x = gx - 1
        for dy, dx in shape:
            put(g, gx + dx, gy + dy, 'W')
        ends = (gy + shape[0][0], gy + shape[-1][0])
        put(g, gx + shape[0][1], ends[0], 'Z'); put(g, gx + shape[-1][1], ends[1], 'Z')
        if pose == "aim":
            # pulled back past the hand to the cheek, an arrow along it pointing forward
            nock = (gx - 5, gy - 2)
            for x in range(nock[0] + 1, gx + 5):
                put(g, x, nock[1], 'W')
            put(g, gx + 5, nock[1], 'H')
            draw_line(g, (gx + shape[0][1], ends[0] + 1), nock, 'Z', lab)
            draw_line(g, nock, (gx + shape[-1][1], ends[1] - 1), 'Z', lab)
        else:
            for y in range(ends[0] + 1, ends[1]):
                if 0 <= y < W and lab[y][string_x] == '.' and get(g, string_x, y) == '.':
                    put(g, string_x, y, 'Z')
    else:
        for dy, dx in BOW_FRONT:
            put(g, gx + out * dx, gy + dy, 'W')
        string_x = gx + out * BOW_FRONT[0][1]
        top, bottom = gy + BOW_FRONT[0][0], gy + BOW_FRONT[-1][0]
        if pose == "aim":
            # seen from the front the pull is toward the viewer: the string bends in a pixel,
            # and the arrow's head shows at the grip
            nock = (string_x - out, gy - 1)
            draw_line(g, (string_x, top), nock, 'Z')
            draw_line(g, nock, (string_x, bottom), 'Z')
            put(g, gx, gy - 1, 'H')
        else:
            for y in range(top, bottom + 1):
                if get(g, string_x, y) == '.':
                    put(g, string_x, y, 'Z')
    if glint:
        put(g, gx + (2 if f.d == "e" else 0), gy - 4, 'w')
    hand_px = hand_pixels(f, hand_side)
    return outline(without(g, hand_px), keep_clear=hand_px)

# ------------------------------------------------------------------ off hand (new set)

STEEL_SHIELD_FRONT = [".SSSSS.",
                      "SUUUUUS",
                      "SUUHUUS",
                      "SUHHHUS",
                      "SUUHUUS",
                      "SUUUUUS",
                      ".SUUUS.",
                      "..SSS.."]
STEEL_SHIELD_BACK = [".SSSSS.",
                     "SDDDDDS",
                     "SDDDDDS",
                     "SEEEEES",
                     "SDDDDDS",
                     "SDDDDDS",
                     ".SDDDS.",
                     "..SSS.."]


def steel_shield(f, pose="held", glint=False):
    """A steel-rimmed heater shield, blue with a steel boss."""
    return shield(f, pose, glint, front=STEEL_SHIELD_FRONT, back=STEEL_SHIELD_BACK,
                  side=("D", "S"))


SPELLBOOK_FRONT = ["VVVVY",
                   "VVGVY",
                   "VGGGY",
                   "VVGVY",
                   "VVVVY",
                   "VVVVY"]
SPELLBOOK_BACK = ["YVVVV",
                  "YVVVV",
                  "YVVVV",
                  "YVVVV",
                  "YVVVV",
                  "YVVVV"]


def spellbook(f, pose="held", glint=False):
    """A red book with a gold sigil, held in the off hand: its cover faces out in the front
    views, its pages' edge shows from behind, and its spine peeks past the chest in the side
    view. Taking it out turns it from its spine to its cover."""
    return shield(f, pose, glint, front=SPELLBOOK_FRONT, back=SPELLBOOK_BACK, side=("V", "V"),
                  side_heights={"edge": 1, "half": 2, "held": 4}, edge="V",
                  half=lambda pattern: [row[1:4] for row in pattern])


# item id -> function(frame) -> grid. Must match the items' worn_texture in data/items/.
WORN = {
    "leather_cap": leather_cap,
    "padded_tunic": padded_tunic,
    "cloth_trousers": cloth_trousers,
    "leather_boots": leather_boots,
    "leather_gloves": leather_gloves,
    "bone_amulet": bone_amulet,
    "iron_sword": iron_sword,
    "rusty_dagger": rusty_dagger,
    "wooden_shield": wooden_shield,
    # Helmets, chest and legs (2026-12-12).
    "wizard_hat": wizard_hat,
    "archer_cloak": archer_cloak,
    "warrior_helmet": warrior_helmet,
    "wizard_robe": wizard_robe,
    "leather_jerkin": leather_jerkin,
    "platebody": platebody,
    "chainmail": chainmail,
    "platelegs": platelegs,
    "leather_pants": leather_pants,
    "robe_skirt": robe_skirt,
    # Weapons (2026-12-12). Two-handed ones are drawn in the main hand only.
    **{name: weapon(name) for name in ("dagger", "shortsword", "longsword", "greatsword", "spear",
                                       "greatspear", "club", "greatclub", "mace", "greatmace",
                                       "staff", "wand", "polearm")},
    "bow": bow,
    "throwing_daggers": throwing_daggers,
    # Off hand (2026-12-12). The off-hand dagger and wand are the main-hand ones in the other hand.
    "shield": steel_shield,
    "spellbook": spellbook,
    "offhand_dagger": weapon("dagger", off_side),
    "offhand_wand": weapon("wand", off_side),
}
# Weapons: their draw_texture columns, in order (taking it out). Main hand: pointing down from the
# hip, straight out, then up into the held pose with a glint. Shield: edge-on, turning, then full
# face with a glint.
DRAW_POSES = {
    "iron_sword": [("down", False), ("out", False), ("held", True)],
    "rusty_dagger": [("down", False), ("out", False), ("held", True)],
    "wooden_shield": [("edge", False), ("half", False), ("held", True)],
}
# The new weapons and off-hand items take out the same way as the sword or the shield.
DRAW_POSES.update({item: DRAW_POSES["iron_sword"] for item in (
    "dagger", "shortsword", "longsword", "greatsword", "spear", "greatspear", "club", "greatclub",
    "mace", "greatmace", "staff", "wand", "polearm", "bow", "throwing_daggers", "offhand_dagger",
    "offhand_wand")})
DRAW_POSES.update({item: DRAW_POSES["wooden_shield"] for item in ("shield", "spellbook")})


# Weapons that attack (main hand): how each kind follows the attack frames (build_parts.py ATTACK_F,
# a frame's weapon_pose). Slashing weapons sweep from raised to out to down; stabbing ones thrust
# straight out and hold it ("down" becomes "out"); the bow stays drawn while the body moves.
# Must match each item's attack_effect in data/items/ (slash or stab). Off-hand items always hold.
ATTACK_POSE_MAPS = {"slash": {}, "stab": {"down": "out"}}
ATTACK_STYLES = {
    **{item: "slash" for item in ("iron_sword", "shortsword", "longsword", "greatsword", "club",
                                  "greatclub", "mace", "greatmace", "staff")},
    **{item: "stab" for item in ("rusty_dagger", "dagger", "spear", "greatspear", "polearm",
                                 "throwing_daggers", "wand")},
}
# The bow (added 2026-12-14, owner: "the bow ready animation should be drawing the bow and the
# fire should be shooting it"): drawn with an arrow nocked in the combat stance, loosed in the
# attack's strike and follow through, drawn again as it recovers. (animation, weapon pose) ->
# bow pose; everything else is "held".
BOW_POSES = {("ready", "held"): "aim", ("attack", "held"): "aim", ("attack", "out"): "loose",
             ("attack", "down"): "loose"}
# Off-hand weapons (dual wielding): how they follow the off hand's attack frames (build_parts.py
# ATTACK_OFF_F, a frame's off_pose). Must match each item's attack_effect in data/items/.
OFF_ATTACK_STYLES = {"offhand_dagger": "stab", "offhand_wand": "stab"}


def held_pose(item, f):
    """The pose an item is drawn in for a character frame: "held", except a main-hand weapon in
    an attack frame (ATTACK_STYLES) or an off-hand one in the off hand's (OFF_ATTACK_STYLES)."""
    if item == "bow":
        return BOW_POSES.get((f.anim, f.weapon_pose), "held")
    if item in OFF_ATTACK_STYLES:
        return ATTACK_POSE_MAPS[OFF_ATTACK_STYLES[item]].get(f.off_pose, f.off_pose)
    style = ATTACK_STYLES.get(item)
    if style is None:
        return "held"
    return ATTACK_POSE_MAPS[style].get(f.weapon_pose, f.weapon_pose)


def paint(image, grid, column, row):
    """Paints a grid into a sheet at a frame's place (frames the size of the grid)."""
    px = image.load()
    size = len(grid)
    for (x, y), rgba in colour(grid).items():
        px[column * size + x, row * size + y] = rgba


def sheet(columns, size=W):
    return Image.new("RGBA", (columns * size, len(DIRS) * size), (0, 0, 0, 0))


def build(root=ROOT):
    worn = {k: fn for k, fn in WORN.items() if k not in DRAW_POSES}
    plain, gripping = list(frames()), list(frames(grip=True))
    sheets = {k: sheet(COLS) for k in worn}
    grips = {k: sheet(COLS) for k in worn}
    for (r, col, fr), (_, _, gr) in zip(plain, gripping):
        for item, fn in worn.items():
            paint(sheets[item], fr.finish(fn(fr)), col, r)
            paint(grips[item], gr.finish(fn(gr)), col, r)
    held = {k: sheet(COLS + DRAW_COLUMNS, HELD) for k in DRAW_POSES}
    for item, poses in DRAW_POSES.items():
        for r, col, fr in (gripping if item in TWO_HANDED else plain):
            paint(held[item], held_finish(fr, WORN[item](fr, held_pose(item, fr))), col, r)
        for r, d in enumerate(DIRS):
            idle = Frame(d, "idle", 0)
            for col, (pose, glint) in enumerate(poses):
                paint(held[item], held_finish(idle, WORN[item](idle, pose, glint)), COLS + col, r)
    for item, image in sheets.items():
        art_lock.save(image, root / f"char_gear_{item}.png")
        if grips[item].tobytes() != image.tobytes():
            art_lock.save(grips[item], root / f"char_gear_{item}_grip.png")
    for item, image in held.items():
        art_lock.save(image, root / f"char_gear_{item}_held.png")
    return sheets, held


if __name__ == "__main__":
    build()
    print(f"Gear sheets written to {ROOT}")
