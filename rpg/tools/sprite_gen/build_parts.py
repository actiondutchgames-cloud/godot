"""Builds every character customization part as an animation sheet.

Run from anywhere:  python tools/sprite_gen/build_parts.py
Overwrites assets/sprites/characters/parts/<slot>/<id>.png. See Documentation/CharacterArt.md.
Parts that look different with both hands on a two-handed weapon (the body and tops, whose
arms move; boots that show more under the shorter arms) also get <id>_grip.png, the same grid
with the grip pose (two_hand_grip), which Godot bakes while a two-handed weapon is out.


Sheet layout (every part PNG): 62 columns x 8 rows of 32x32 frames.
  columns: 0-3 idle | 4-11 walk | 12-19 run | 20-27 jump | 28-30 hit | 31-33 crouch | 34-37 climb | 38-43 die
           | 44-49 roll (added 2026-12-12) | 50-53 attack (added 2026-12-13) | 54-57 ready (the combat
           stance, added 2026-12-14) | 58-61 attack_off (the off hand's swing when dual wielding,
           added 2026-12-14); all at the end, so every older column kept its place
  (ANIMS below; CharacterSheet.ANIMATIONS in Godot must match)
  rows:    0 S | 1 SE | 2 E | 3 NE | 4 N | 5 NW | 6 W | 7 SW   (CharacterSheet.DIRECTIONS order)
           The west rows are their east twins (MIRROR_BASE) drawn flipped, but in SW and NW with
           the weapon arm swapped first, so the weapon stays in the right hand (added 2026-12-14;
           before, Godot mirrored the east rows and the weapon changed hands).
Grey keys as before: 240 accent, 200 base, 120 shadow, 60 detail; navy outline, belt, buckle, glint fixed.

Each frame is built from labelled pieces (head, torso, near arm, legs), then every part
is cut out of those labels. Labels:
  head:  o outline, h hair, l hair shine, s skin, k cheek, m mouth
  torso: c core, u shoulder/upper arm, f forearm, x hand, n neck, L fold line, b belt, y buckle,
         q collar, r collar/neck corner, v neck dip, j button, P nipple, t tank strap
  legs:  p trouser, C cuff row (top of boot), F foot
"""
from pathlib import Path
from PIL import Image
import art_lock

PROJECT = Path(__file__).resolve().parents[2]
ROOT = str(PROJECT / "assets" / "sprites" / "characters" / "parts")
W = 32
DIRS = ["s", "se", "e", "ne", "n", "nw", "w", "sw"]
# West views: drawn as their east twin, then flipped. In SW and NW the hands swap roles first
# (HAND_SWAPPED), so after the flip the right hand still holds the weapon. W stays a plain mirror:
# in profile the weapon points forward either way.
MIRROR_BASE = {"nw": "ne", "w": "e", "sw": "se"}
HAND_SWAPPED = ("nw", "sw")
# (name, first column, frame count); must match CharacterSheet.ANIMATIONS in Godot
ANIMS = [("idle", 0, 4), ("walk", 4, 8), ("run", 12, 8), ("jump", 20, 8), ("hit", 28, 3),
         ("crouch", 31, 3), ("climb", 34, 4), ("die", 38, 6), ("roll", 44, 6), ("attack", 50, 4),
         ("ready", 54, 4),
         ("attack_off", 58, 4)]
COLS = sum(n for _, _, n in ANIMS)
NAVY = (0x23, 0x23, 0x3d, 255); BELT = (0x6b, 0x42, 0x26, 255); BUCK = (0xea, 0xc4, 0x5c, 255)
GLINT = (0xff, 0xfb, 0xf0, 255)
KEY = {'w': GLINT, 'A': (240, 240, 240, 255), 'b': (200, 200, 200, 255), 'S': (120, 120, 120, 255),
       'D': (60, 60, 60, 255), 'o': NAVY, 'e': NAVY, 'L': BELT, 'Y': BUCK}


def blank():
    return [['.'] * W for _ in range(W)]


def rows(spec):
    """spec: {y: (start_x, text)} -> 32x32 grid."""
    g = blank()
    for y, (x0, txt) in spec.items():
        for i, ch in enumerate(txt):
            if ch != ' ':
                g[y][x0 + i] = ch
    return g


def shift(g, dx=0, dy=0):
    out = blank()
    for y in range(W):
        for x in range(W):
            if g[y][x] != '.':
                ny, nx = y + dy, x + dx
                if 0 <= ny < W and 0 <= nx < W:
                    out[ny][nx] = g[y][x]
    return out


def over(a, b):
    """b drawn over a."""
    out = [r[:] for r in a]
    for y in range(W):
        for x in range(W):
            if b[y][x] != '.':
                out[y][x] = b[y][x]
    return out


def shade_right(g, keys='b'):
    out = [r[:] for r in g]
    for y in range(W):
        for x in range(W):
            if g[y][x] in keys and (x + 1 >= W or g[y][x + 1] in '.o'):
                out[y][x] = 'S'
    return out


def n4(y, x):
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        if 0 <= y + dy < W and 0 <= x + dx < W:
            yield y + dy, x + dx


def outline_from(labels, fill, part, extra_ok='o'):
    """Copy template outline pixels that touch the filled area into the part."""
    for y in range(W):
        for x in range(W):
            if labels[y][x] in extra_ok and part[y][x] == '.':
                if any(fill(labels[ny][nx]) for ny, nx in n4(y, x)):
                    part[y][x] = 'o'
    return part


def auto_outline(part):
    """Navy ring around every coloured pixel (4-neighbours)."""
    out = [r[:] for r in part]
    for y in range(W):
        for x in range(W):
            if part[y][x] == '.' and any(part[ny][nx] not in '.o' for ny, nx in n4(y, x)):
                out[y][x] = 'o'
    return out

# ------------------------------------------------------------------ heads (rows 6-19)

def s(n): return 's' * n
def h(n): return 'h' * n
def c(n): return 'c' * n


HEAD = {
    "s": rows({6: (10, "o" * 12), 7: (8, "oo" + h(12) + "oo"), 8: (7, "ohhllhhhhhhhhllhho"),
               9: (6, "ohhhllhhhhhhhhllhhho"), 10: (6, "o" + h(18) + "o"), 11: (6, "o" + h(18) + "o"),
               12: (6, "ohhhhsshhhhhhsshhhho"), 13: (6, "ohh" + s(14) + "hho"),
               14: (5, "osh" + s(16) + "hso"), 15: (5, "osh" + s(16) + "hso"), 16: (5, "osh" + s(16) + "hso"),
               17: (6, "osk" + s(14) + "kso"), 18: (6, "o" + s(8) + "mm" + s(8) + "o"), 19: (7, "o" * 18)}),
    "se": rows({6: (10, "o" * 12), 7: (8, "oo" + h(12) + "oo"), 8: (7, "ohhhllhhhhhhhhllho"),
                9: (6, "ohhhhllhhhhhhhhllhho"), 10: (6, "o" + h(18) + "o"), 11: (6, "o" + h(18) + "o"),
                12: (6, "o" + h(6) + "ss" + h(6) + "ss" + "hh" + "o"), 13: (6, "o" + h(4) + s(14) + "o"),
                14: (5, "osh" + h(2) + s(15) + "o"), 15: (5, "oshh" + s(16) + "o"), 16: (5, "oshh" + s(16) + "o"),
                17: (6, "ohssk" + s(12) + "kso"), 18: (6, "o" + s(10) + "mm" + s(6) + "o"), 19: (7, "o" * 18)}),
    "e": rows({7: (11, "o" * 10), 8: (9, "oo" + h(10) + "oo"), 9: (8, "o" + h(9) + "ll" + h(3) + "o"),
               10: (8, "o" + h(14) + "o"), 11: (8, "o" + h(14) + "o"),
               12: (8, "o" + h(11) + "ss" + "h" + "o"), 13: (8, "o" + h(8) + s(6) + "o"),
               14: (8, "o" + h(5) + s(9) + "o"), 15: (8, "o" + h(4) + "o" + s(9) + "o"),
               16: (8, "o" + h(4) + "o" + s(9) + "o"), 17: (8, "o" + h(3) + s(8) + "k" + s(2) + "o"),
               18: (9, "o" + h(1) + s(9) + "m" + s(1) + "o"), 19: (10, "o" * 12)}),
    "ne": rows({6: (10, "o" * 12), 7: (8, "oo" + h(12) + "oo"), 8: (7, "ohhllhhhhhhhhhhhho"),
                9: (6, "ohhhllhhhhhhhhhhhhho"), 10: (6, "o" + h(18) + "o"), 11: (6, "o" + h(18) + "o"),
                12: (6, "o" + h(18) + "o"), 13: (6, "o" + h(18) + "o"), 14: (6, "o" + h(16) + "ss" + "o"),
                15: (6, "o" + h(15) + s(3) + "o"), 16: (6, "o" + h(15) + s(3) + "o"),
                17: (6, "o" + h(15) + s(3) + "o"), 18: (6, "o" + h(14) + s(4) + "o"), 19: (7, "o" * 18)}),
    "n": rows({6: (10, "o" * 12), 7: (8, "oo" + h(12) + "oo"), 8: (7, "ohhllhhhhhhhhllhho"),
               9: (6, "ohhhllhhhhhhhhllhhho"), 10: (6, "o" + h(18) + "o"), 11: (6, "o" + h(18) + "o"),
               12: (6, "o" + h(18) + "o"), 13: (6, "o" + h(18) + "o"), 14: (5, "os" + h(18) + "so"),
               15: (5, "os" + h(18) + "so"), 16: (5, "os" + h(18) + "so"), 17: (6, "o" + h(18) + "o"),
               18: (6, "osss" + h(12) + "ssso"), 19: (7, "o" * 18)}),
}

# Rounder skull and chin: outline extents (first, last column) per row. Pixels outside are cut
# and the cut edge gets a new outline, so the head reads as a ball rather than a box.
ROUND = {d: {6: (11, 20), 7: (9, 22), 8: (8, 23), 9: (7, 24), 18: (7, 24), 19: (8, 23)}
         for d in ("s", "se", "ne", "n")}
ROUND["e"] = {7: (12, 19), 8: (10, 21), 9: (9, 22)}


def round_head(g, profile):
    g = [r[:] for r in g]
    for y, (x0, x1) in profile.items():
        for x in range(W):
            if not x0 <= x <= x1:
                g[y][x] = '.'
    out = [r[:] for r in g]
    for y in range(W):
        for x in range(W):
            if g[y][x] not in '.o' and any(g[ny][nx] == '.' for ny, nx in n4(y, x)):
                out[y][x] = 'o'
    return out


HEAD_SQUARE = HEAD   # the first heads, before rounding: the "classic" hair style keeps their top
HEAD = {d: round_head(g, ROUND[d]) for d, g in HEAD.items()}
# The side view's skull bulges out at the back (rows 11-14) and tucks in towards the nape,
# so the back of the head is an arc instead of a flat edge.
for y in range(11, 15):
    HEAD["e"][y][7] = 'o'
    HEAD["e"][y][8] = 'h'
for y, x in ((17, 8), (18, 9)):
    HEAD["e"][y][x] = '.'
    HEAD["e"][y][x + 1] = 'o'
# Fringe tips: a few hair pixels hanging below the fringe line, so the bangs look cut, not ruled.
FRINGE_TIPS = {"s": (13, 14, 18), "se": (15, 16, 20)}
for d, tips in FRINGE_TIPS.items():
    for x in tips:
        HEAD[d][13][x] = 'h'
# The head (and everything on it) is drawn this many rows lower than the labels above, because
# the torso is one row shorter than it was (see TORSO). Rows below are given before the drop.
HEAD_DROP = 1


# eyes: (x, y, width, outer side -1 left / +1 right)
EYES = {"s": [(10, 15, 2, -1), (20, 15, 2, 1)], "se": [(12, 15, 2, -1), (21, 15, 2, 1)],
        "e": [(19, 15, 2, -1)], "ne": [], "n": []}


def hair_overlay(d, style):
    """Edits on top of the head labels for short (a cowlick), long and spiky hair."""
    g = blank()
    def put(y, x, ch): g[y][x] = ch
    if style == "classic":   # the first short hair: squarer top, straight fringe, no cowlick
        top = [y for y in ROUND[d] if y < 12]
        for y in top:
            for x in range(W):
                if HEAD_SQUARE[d][y][x] != '.':
                    put(y, x, HEAD_SQUARE[d][y][x])
        for x in FRINGE_TIPS.get(d, ()):
            put(13, x, 's')
    if style == "short":   # a small tuft swept to the right, opening the top outline
        tx, dy = {"s": (15, 0), "se": (16, 0), "e": (14, 1), "ne": (16, 0), "n": (15, 0)}[d]
        for x, y, ch in ((tx + 1, 3, 'o'), (tx + 2, 3, 'o'), (tx, 4, 'o'), (tx + 1, 4, 'l'), (tx + 2, 4, 'h'),
                         (tx + 3, 4, 'o'), (tx - 1, 5, 'o'), (tx, 5, 'h'), (tx + 1, 5, 'h'), (tx + 2, 5, 'o'),
                         (tx, 6, 'h'), (tx + 1, 6, 'h')):
            put(y + dy, x, ch)
    if style == "long":
        left = d in ("s", "se", "n")
        if left or d == "n":
            for y in range(14, 22):
                put(y, 5, 'o'); put(y, 6, 'h')
            for y in list(range(14, 17)) + list(range(20, 22)):
                put(y, 7, 'h')
            put(22, 6, 'o')
        if d in ("s", "n"):
            for y in range(14, 22):
                put(y, 26, 'o'); put(y, 25, 'h')
            for y in list(range(14, 17)) + list(range(20, 22)):
                put(y, 24, 'h')
            put(22, 25, 'o')
        if d == "s":   # side-swept fringe (as on the locked front)
            put(12, 11, 'h'); put(12, 12, 'h'); put(12, 18, 's'); put(12, 19, 's'); put(12, 20, 's')
        if d == "se":
            for y in range(14, 22):
                put(y, 26, 'o'); put(y, 25, 'h')
            put(22, 25, 'o')
        if d == "e":
            for y in range(14, 22):
                put(y, 7, 'o')
                for x in range(8, 12): put(y, x, 'h')
                if y >= 17: put(y, 12, 'o')
            for x in range(7, 13): put(22, x, 'o')
        if d in ("ne", "n"):
            lo, hi = (8, 21) if d == "ne" else (7, 24)
            for y in range(17, 22):
                put(y, lo - 1, 'o'); put(y, hi + 1, 'o')
                for x in range(lo, hi + 1): put(y, x, 'h')
            for x in range(lo, hi + 1): put(22, x, 'o')
            if d == "ne":
                for y in range(14, 17): put(y, 5, 'o'); put(y, 6, 'h')
    if style == "spiky":
        dx = 1 if d in ("se", "ne") else 0
        dy, lo, hi, tips = (1, 9, 22, (10, 14, 17, 20)) if d == "e" else (0, 8, 23, tuple(t + dx for t in (9, 13, 18, 22)))
        for x in range(lo, hi + 1):
            put(6 + dy, x, 'h'); put(7 + dy, x, 'h')
        for y in (6 + dy, 7 + dy): put(y, lo - 1, 'o'); put(y, hi + 1, 'o')
        for k, t in enumerate(tips):
            put(3 + dy, t, 'o')
            put(4 + dy, t - 1, 'o'); put(4 + dy, t, 'l' if k < 2 else 'h'); put(4 + dy, t + 1, 'o')
            put(5 + dy, t - 2, 'o'); put(5 + dy, t + 2, 'o')
            for x in range(t - 1, t + 2): put(5 + dy, x, 'h')
        put(5 + dy, lo - 1, 'o'); put(5 + dy, hi + 1, 'o')
    return g

# ------------------------------------------------------------------ torsos (rows 20-26)

TORSO = {
    "s": rows({20: (8, "ouuttqrnnrqttuuo"), 21: (7, "ouuu" + c(3) + "qvvq" + c(3) + "uuuo"),
               22: (7, "offLcPccjcccPcLffo"), 23: (7, "offLbbbbyybbbbLffo"),
               24: (7, "oxxL" + c(4) + "j" + c(5) + "Lxxo"), 25: (7, "ooou" + c(10) + "uooo"), 26: (8, "o" * 16)}),
    "se": rows({20: (8, "ouuttcqrnnrqttuo"), 21: (7, "ouuu" + c(4) + "qvvq" + c(3) + "uo"),
                22: (7, "offLccPccjccPcLfo"), 23: (7, "offLbbbbbyybbbLfo"),
                24: (7, "oxxL" + c(5) + "j" + c(4) + "Lxo"), 25: (7, "ooou" + c(10) + "uoo"), 26: (8, "o" * 15)}),
    "e": rows({20: (10, "occccttnnqo"), 21: (10, "o" + c(9) + "o"), 22: (10, "o" + c(7) + "Pco"),
               23: (10, "o" + "b" * 7 + "ybo"), 24: (10, "o" + c(7) + "jco"), 25: (10, "o" + c(9) + "o"),
               26: (11, "o" * 9)}),
    "ne": rows({20: (8, "ouutt" + c(7) + "ttuo"), 21: (7, "ouuu" + c(11) + "uo"),
                22: (7, "offL" + c(10) + "Lfo"), 23: (7, "offL" + "b" * 10 + "Lfo"),
                24: (7, "oxxL" + c(10) + "Lxo"), 25: (7, "ooou" + c(10) + "uoo"), 26: (8, "o" * 15)}),
    "n": rows({20: (8, "ouutt" + c(6) + "ttuuo"), 21: (7, "ouuu" + c(10) + "uuuo"),
               22: (7, "offL" + c(10) + "Lffo"), 23: (7, "offL" + "b" * 10 + "Lffo"),
               24: (7, "oxxL" + c(10) + "Lxxo"), 25: (7, "ooou" + c(10) + "uooo"), 26: (8, "o" * 16)}),
}


def slim_torso(g, d):
    """Makes a torso template smaller: 2px narrower (1px in the side view) by cutting core
    columns, and one row shorter by dropping the upper-chest row (21) and moving the shoulder
    row (20) down into its place."""
    cut = (12,) if d == "e" else (11, 20)
    mid = 16
    out = blank()
    for y in range(W):
        for x in range(W):
            if x in cut or g[y][x] == '.':
                continue
            nx = x + sum(1 for c in cut if c < mid and x < c) - sum(1 for c in cut if c >= mid and x > c)
            out[y][nx] = g[y][x]
    out[21] = out[20]
    out[20] = ['.'] * W
    return out


TORSO = {d: slim_torso(g, d) for d, g in TORSO.items()}


SIDE_ARM = {
    0: {21: (13, "ouuL"), 22: (13, "ouuL"), 23: (13, "offL"), 24: (13, "oxxo"), 25: (14, "oo")},
    # upper arm leans forward, elbow bends a little
    1: {21: (13, "ouuL"), 22: (14, "ouuL"), 23: (14, "offL"), 24: (15, "oxxo"), 25: (16, "oo")},
    -1: {21: (13, "ouuL"), 22: (12, "ouuL"), 23: (12, "offL"), 24: (11, "oxxo"), 25: (12, "oo")},
    # running: forearm bent up and forward
    2: {21: (13, "ouuL"), 22: (14, "ouuooo"), 23: (14, "offxxo"), 24: (14, "oooooo")},
    # running: elbow pulled back, forearm hanging behind
    -2: {21: (13, "ouuL"), 22: (10, "ooouuL"), 23: (10, "oxxffL"), 24: (10, "ooooo")},
}


def side_arm(pose):
    """Near arm for the side view: -2..2, back to front."""
    return rows(SIDE_ARM[pose])


# arm columns for front-type views: (interior columns, outline column); inner cell is next to the body
FRONT_ARMS = {"s": [((10, 9), 8), ((21, 22), 23)], "n": [((10, 9), 8), ((21, 22), 23)],
              "se": [((10, 9), 8), ((21,), 22)], "ne": [((10, 9), 8), ((21,), 22)]}


def set_arm_length(g, cols, outline, d, raised=False):
    """Moves the hand up (d<0, arm shorter) or down (d>0, longer). cols[0] is the inner column.
    raised: the arm is up above the head (climbing), so only the shoulder is left at the side,
    closed off under row 21; no hand or forearm stays behind next to the body."""
    g = [r[:] for r in g]
    hand = 24 + d
    for y in range(22, 27):
        if raised: inner, rest, edge = 'o', ('o' if y == 22 else '.'), '.'
        elif y < hand: inner = rest = 'f'; edge = 'o'
        elif y == hand: inner = rest = 'x'; edge = 'o'
        elif y == hand + 1: inner = rest = edge = 'o'
        else: inner, rest, edge = 'o', ('o' if y == 26 == hand + 2 else '.'), '.'
        g[y][cols[0]] = inner
        for x in cols[1:]: g[y][x] = rest
        g[y][outline] = edge
    return g


def two_hand_grip(g, d, swapped=False):
    """Both hands on one weapon in front of the body (EquipmentLook: two-handed weapons out). In
    the front views the right arm (left on screen) keeps its pose and the left forearm crosses
    the hips under the belt, its hand next to the right one; the row under the forearm becomes
    an arm line. In the back views both forearms reach forward out of sight. In the side view the
    near forearm is raised forward and the far hand shows just past it. swapped: the hands' roles
    swapped (HAND_SWAPPED): in the front views the arm on the left of the screen crosses to the
    one on the right."""
    g = [r[:] for r in g]
    if d in ("s", "se") and swapped:
        (cols, outline) = FRONT_ARMS[d][0]
        elbow = min(cols)
        hand = min(FRONT_ARMS[d][1][0]) - 1
        for x in range(elbow, hand + 1):
            g[24][x] = 'x' if x > hand - 2 else 'f'
            g[25][x] = 'o' if x > hand - 2 or x < 11 else 'L'
        g[24][outline] = g[25][outline] = 'o'
        g[26][outline] = '.'
    elif d in ("s", "se"):
        (cols, outline) = FRONT_ARMS[d][1]
        elbow = max(cols)
        for x in range(11, elbow + 1):
            g[24][x] = 'x' if x < 13 else 'f'
            g[25][x] = 'o' if x < 13 or x > 20 else 'L'
        g[24][outline] = g[25][outline] = 'o'
        g[26][outline] = '.'
    elif d in ("n", "ne"):
        for cols, outline in FRONT_ARMS[d]:
            g = set_arm_length(g, cols, outline, -1)
            for x in cols:
                g[23][x] = 'f'
    else:
        g = over(g, side_arm(2))
        for x, ch in ((19, 'x'), (20, 'x'), (21, 'o')):
            g[23][x] = ch
        for x in (19, 20, 21):
            g[22][x] = g[24][x] = 'o'
    return g


# ------------------------------------------------------------------ legs

def leg(hip_x, foot_x, lift, width, toe, foot_rows=2):
    """Returns a grid with one leg. hip_x/foot_x = leftmost interior column at top/bottom.
    toe: -1 extends foot left, +1 right, 0 none. foot_rows: rows of boot under the cuff."""
    g = blank()
    top, bottom = 25, 30 - lift          # bottom = outline row
    last = bottom - 1
    interior = set()
    for y in range(top, bottom):
        t = (y - top) / max(1, last - top)
        x0 = round(hip_x + (foot_x - hip_x) * t)
        for x in range(x0, x0 + width):
            lab = 'F' if y >= bottom - foot_rows else ('C' if y == bottom - foot_rows - 1 else 'p')
            g[y][x] = lab; interior.add((y, x))
        if y == last and toe:
            tx = x0 - 1 if toe < 0 else x0 + width
            g[y][tx] = 'F'; interior.add((y, tx))
    out = [r[:] for r in g]
    for y in range(W):
        for x in range(W):
            if (y, x) in interior:
                continue
            near = any((ny, nx) in interior for ny, nx in n4(y, x))
            diag_below = any((y - 1, x + d) in interior for d in (-1, 1)) and y == bottom
            if near or diag_below:
                out[y][x] = 'o'
    return out

# poses ---------------------------------------------------------------
# Every frame is a pose: a dict made by F() (front, back and diagonal views) or S() (side view).
# Shared fields:
#   bob     body offset in px; negative is up. Feet stay down unless `legs` moves them.
#   head    head offset; defaults to bob. It may lag the body by a frame (the head sinks into the
#           collar, then catches up) for follow-through, but is never higher than the body.
#   legs    moves both legs up (negative) for airborne frames; lifts then tuck the feet.
#   squint  eyes shut (hit, die), whatever the eye style.
#   lie     None, or lying flat: the standing pose turned on its side, head behind, and moved
#           this many px from resting on the ground (negative is up).
#   turn    (rolling) quarter turns clockwise of the finished frame about ROLL_PIVOT, 0 to 3,
#           or "flip": upside down about ROLL_PIVOT (rolling toward or away from the viewer).
#   view    draw this frame in another view's pose (rolling over toward the viewer shows the back).
#   weapon  (attacking) how the main-hand weapon points in this frame: "held" (raised, as at
#           rest), "out" (straight out) or "down"; build_gear.py adapts it to each weapon.
#   off     the same for an off-hand weapon (dual wielding, the attack_off frames).
# F(): ll / lr lift the left / right foot; al / ar change the left / right arm length (negative =
#   hand up); spread moves both feet outward (crouch, landing); hands = (left, right) hands
#   raised above the head: 0 no, 1 holding, 2 reaching (climbing).
# S(): nf / ff = near / far foot x, nl / fl their lifts (both hips at x=14); arm = SIDE_ARM pose;
#   lean moves head and body forward (negative: back).


def F(ll=0, lr=0, bob=0, al=0, ar=0, head=None, legs=0, spread=0, squint=False, hands=(0, 0), lie=None,
      turn=0, view=None, weapon="held", off="held"):
    return dict(ll=ll, lr=lr, bob=bob, al=al, ar=ar, head=bob if head is None else head, legs=legs,
                spread=spread, squint=squint, hands=hands, lie=lie, turn=turn, view=view, weapon=weapon,
                off=off)


def S(nf=15, nl=0, ff=13, fl=0, bob=0, arm=0, lean=0, head=None, legs=0, squint=False, lie=None, turn=0,
      weapon="held", off="held"):
    return dict(nf=nf, nl=nl, ff=ff, fl=fl, bob=bob, arm=arm, lean=lean, head=bob if head is None else head,
                legs=legs, squint=squint, lie=lie, turn=turn, view=None, weapon=weapon,
                off=off)


# An auto attack (added 2026-12-13): wind up with the weapon hand raised, strike with a small dip
# forward, follow through, recover. main: the field of the weapon arm's length ("al" when the
# right hand is on the left of the screen, S and SE; "ar" in NE and N).
def ATTACK_F(main, hand="weapon"):
    return [F(bob=-1, head=0, **{main: -2, hand: "held"}), F(bob=1, **{main: 1, hand: "out"}),
            F(bob=1, head=2, **{main: 1, hand: "down"}), F()]


# The off hand's attack when dual wielding (added 2026-12-14): the same swing with the other arm
# (off: its arm field), moving the off-hand weapon (the pose's off field). In the side view that
# arm is behind the body, so only the body moves.
def ATTACK_OFF_F(off):
    return ATTACK_F(off, "off")


# Combat ready (added 2026-12-14, owner: a "combat ready" half crouch while in combat): knees
# bent, feet apart, the weapon hand up a little, breathing low. Shown instead of idle while the
# weapons are out. main: as for ATTACK_F.
def READY_F(main):
    return [F(bob=2, spread=1, **{main: -1}), F(bob=2, spread=1, **{main: -1}),
            F(bob=1, head=2, spread=1, **{main: -1}), F(bob=1, spread=1, **{main: -1})]


# A dodge roll's ball: squatted as low as the legs allow, head tucked, arms in, eyes shut.
def ROLL_BALL_F(turn=0, view=None):
    return F(bob=3, head=6, al=1, ar=1, spread=1, squint=True, turn=turn, view=view)


def ROLL_BALL_S(turn=0):
    return S(17, 0, 11, 0, 3, lean=1, head=6, squint=True, turn=turn)


# Rolling frames turn about this point (frame pixels; between pixels, so quarter turns stay on
# the grid): the middle of the tucked ball.
ROLL_PIVOT = (15.5, 21.5)
# The row the feet stand on.
GROUND_ROW = 30


def roll_turn(g, turn, pivot=ROLL_PIVOT):
    """g turned for a rolling frame: turn quarter turns clockwise about pivot, or "flip" (upside
    down about it). g may be bigger than a frame (held sheets): pivot is in its own pixels."""
    if not turn:
        return g
    size = len(g)
    cx, cy = pivot
    out = [['.'] * size for _ in range(size)]
    for y in range(size):
        for x in range(size):
            if g[y][x] == '.':
                continue
            nx, ny = x, y
            if turn == "flip":
                ny = int(2 * cy - y)
            else:
                for _ in range(turn):
                    nx, ny = int(cx - (ny - cy)), int(cy + (nx - cx))
            if 0 <= nx < size and 0 <= ny < size:
                out[ny][nx] = g[y][x]
    return out


FRONT = {
    # breathing: shoulders rise, hands stay, head lags a frame
    "idle": [F(), F(), F(bob=-1, al=1, ar=1, head=0), F(bob=-1, al=1, ar=1)],
    "walk": [F(), F(1, 0, -1, 1, -1, 0), F(1, 0, -1, 1, -1, -1), F(1, 0, 0, 0, 0, 0),
             F(), F(0, 1, -1, -1, 1, 0), F(0, 1, -1, -1, 1, -1), F(0, 1, 0, 0, 0, 0)],
    # contact, recoil, pass, high (airborne) for each foot; the left foot lands on 0, the right on 4
    "run": [F(0, 1, 0, -2, 1), F(0, 2, 0, -1, 1), F(0, 2, -1, 0, 0, 0), F(1, 0, -2, 1, -1, -1, legs=-1),
            F(1, 0, 0, 1, -2), F(2, 0, 0, 1, -1), F(2, 0, -1, 0, 0, 0), F(0, 1, -2, -1, 1, -1, legs=-1)],
    # anticipation, crouch, stretch, rise (knees tucked), top, fall, land (squash), recover
    "jump": [F(bob=1, al=1, ar=1), F(bob=2, al=1, ar=1, spread=1), F(bob=-1, al=-2, ar=-2, head=0),
             F(2, 2, -3, -2, -2, -2, legs=-3), F(3, 3, -4, -1, -1, legs=-4), F(1, 1, -2, -2, -2, legs=-2),
             F(bob=2, al=1, ar=1, spread=1), F(bob=1)],
    # flinch with the hands up, sag, recover
    "hit": [F(al=-2, ar=-2, squint=True), F(bob=1, al=-1, ar=-1, head=2, squint=True), F(bob=1, head=1)],
    # down in two steps, then held (the last frame holds while crouching)
    "crouch": [F(bob=1, head=1), F(bob=2, head=2, spread=1), F(bob=2, head=3, spread=1)],
    # back view: one hand reaches up while the other foot steps up
    "climb": [F(0, 2, -1, -2, -2, hands=(2, 1)), F(hands=(1, 1), al=-2, ar=-2),
              F(2, 0, -1, -2, -2, hands=(1, 2)), F(hands=(1, 1), al=-2, ar=-2)],
    # struck, knees buckle, slump, fall flat (bounce), lie still (the last frame holds)
    "die": [F(al=-2, ar=-2, squint=True), F(bob=2, al=1, ar=1, head=3, squint=True),
            F(bob=3, al=1, ar=1, head=4, spread=1, squint=True), F(squint=True, lie=-2),
            F(squint=True, lie=0), F(squint=True, lie=0)],
    # dodge roll, 3/4 views (SE, NE; S and N in ROLL_TOWARD): squat, then tucked into a ball that
    # tumbles a full turn forward (clockwise; the west views are mirrored, so they turn the
    # other way), land low, rise
    "roll": [F(bob=3, head=4, al=1, ar=1, spread=1), *(ROLL_BALL_F(turn=t) for t in (1, 2, 3)),
             F(bob=4, head=5, spread=1), F(bob=1, head=2)],
    "attack": ATTACK_F("al"),
    "ready": READY_F("al"),
    "attack_off": ATTACK_OFF_F("ar"),
}
SIDE = {
    "idle": [S(), S(), S(bob=-1, head=0), S(bob=-1)],
    "walk": [S(17, 0, 11, 0, 0, -1), S(16, 0, 12, 1, -1, -1, head=0), S(13, 0, 15, 2, -1, 0, head=-1),
             S(12, 0, 16, 1, 0, 1), S(11, 0, 17, 0, 0, 1), S(12, 1, 16, 0, -1, 1, head=0),
             S(15, 2, 13, 0, -1, 0, head=-1), S(16, 1, 12, 0, 0, -1)],
    # contact (long stride), recoil (knee bends under the body), pass (knee up), high (airborne)
    "run": [S(19, 0, 9, 1, 0, -2, 1), S(16, 0, 11, 2, 0, -1, 1), S(14, 0, 15, 3, -1, 1, 1, head=0),
            S(11, 1, 17, 2, -2, 2, 1, head=-1, legs=-1), S(9, 1, 19, 0, 0, 2, 1), S(11, 2, 16, 0, 0, 1, 1),
            S(15, 3, 14, 0, -1, -1, 1, head=0), S(17, 2, 11, 1, -2, -2, 1, head=-1, legs=-1)],
    "jump": [S(bob=1, arm=-1, lean=1), S(16, 0, 12, 0, 2, -2, 1), S(16, 0, 12, 1, -1, 2, 1, head=0),
             S(16, 2, 13, 3, -3, 2, head=-2, legs=-3), S(15, 3, 13, 3, -4, 1, legs=-4),
             S(16, 1, 12, 1, -2, 2, legs=-2), S(17, 0, 11, 0, 2, -1, 1), S(bob=1)],
    "hit": [S(lean=-1, arm=-1, squint=True), S(14, 0, 12, 0, 1, -1, -1, head=2, squint=True), S(bob=1, head=1)],
    "crouch": [S(16, 0, 12, 0, 1, lean=1, head=1), S(17, 0, 11, 0, 2, lean=1, head=2),
               S(17, 0, 11, 0, 2, lean=1, head=3)],
    "die": [S(lean=-1, arm=-2, squint=True), S(16, 0, 12, 0, 2, head=3, squint=True),
            S(17, 0, 11, 0, 3, lean=1, head=4, squint=True), S(squint=True, lie=-2), S(squint=True, lie=0),
            S(squint=True, lie=0)],
    "roll": [S(16, 0, 12, 0, 3, lean=1, head=4), *(ROLL_BALL_S(turn=t) for t in (1, 2, 3)),
             S(17, 0, 11, 0, 4, lean=1, head=5), S(bob=1, head=2)],
    # elbow drawn back and leaning away, then a step into the strike with the arm thrust forward
    "attack": [S(14, 0, 13, 0, 0, arm=-2, lean=-1, weapon="held"),
               S(18, 0, 11, 0, 0, arm=2, lean=1, weapon="out"),
               S(18, 0, 11, 0, 1, arm=1, lean=1, head=2, weapon="down"), S(weapon="held")],
    # the off arm is behind the body: a lean back, then a step into the strike
    "attack_off": [S(14, 0, 13, 0, 0, lean=-1, off="held"), S(18, 0, 11, 0, 0, lean=1, off="out"),
                   S(18, 0, 11, 0, 1, lean=1, head=2, off="down"), S()],
    # half crouch, leaning in, the weapon arm forward
    "ready": [S(17, 0, 11, 0, 2, arm=1, lean=1), S(17, 0, 11, 0, 2, arm=1, lean=1),
              S(17, 0, 11, 0, 1, arm=1, lean=1, head=2), S(17, 0, 11, 0, 1, arm=1, lean=1)],
}
# Rolling straight toward the viewer (S) or away (N): no turning in the picture plane; the
# middle frame is the other view's ball upside down (head at the bottom: the back shows
# mid-somersault toward the viewer, the face away from them).
ROLL_TOWARD = {
    d: [F(bob=3, head=4, al=1, ar=1, spread=1), ROLL_BALL_F(), ROLL_BALL_F(turn="flip", view=other),
        ROLL_BALL_F(), F(bob=4, head=5, spread=1), F(bob=1, head=2)]
    for d, other in (("s", "n"), ("n", "s"))
}
# Poses that differ by direction: (animation, view) -> poses, instead of FRONT / SIDE.
POSES_FOR = {("roll", d): poses for d, poses in ROLL_TOWARD.items()}
# The weapon hand is on the right of the screen in the back views, and in SW and NW the other
# arm before the flip (HAND_SWAPPED).
for d, main in (("ne", "ar"), ("n", "ar"), ("sw", "ar"), ("nw", "al")):
    POSES_FOR[("attack", d)] = ATTACK_F(main)
    POSES_FOR[("ready", d)] = READY_F(main)
    POSES_FOR[("attack_off", d)] = ATTACK_OFF_F("al" if main == "ar" else "ar")
# Views that use another view's poses: climbing always shows the back, facing the ladder.
VIEW_FOR = {"climb": "n"}


# Front-type legs: 3px wide under the slimmer torso. Hip column (leftmost interior) per side.
FRONT_HIPS = {"s": (11, 18), "n": (11, 18), "se": (11, 17), "ne": (11, 17)}


def front_leg(d, side, lift, spread):
    """One leg in a front, back or 3/4 view. A lifted foot comes toward the viewer: it rises,
    the boot is drawn 1 row shorter (foreshortened, toe hidden) so the trouser and cuff still
    show, and it moves 1px in under the body. Toes point outward (front, back) or right (3/4)."""
    hip = FRONT_HIPS[d][side]
    out = 1 if side else -1
    toe = out if d in ("s", "n") else 1
    foot = hip + out * spread
    if lift:
        foot -= out
        return leg(hip, foot, lift, 3, 0, foot_rows=1)
    return leg(hip, foot, 0, 3, toe)


def legs_for(d, p):
    """Returns the legs grid for a pose."""
    if d == "e":
        g = over(leg(14, p["ff"], p["fl"], 3, 1), leg(14, p["nf"], p["nl"], 3, 1))
    else:
        g = over(front_leg(d, 0, p["ll"], p["spread"]), front_leg(d, 1, p["lr"], p["spread"]))
    return shift(g, dy=p["legs"])


# Raised hands (climbing): skin pixels of the left hand at each height, as written before
# HEAD_DROP; the right hand is the mirror image. Holding: the hand rests on the side of the head.
# Reaching: higher, with the wrist still touching the head so the arm reads as behind it.
HANDS = {1: ((7, 6), (8, 6), (7, 7), (8, 7)),
         2: ((7, 4), (8, 4), (7, 5), (8, 5), (8, 6), (8, 7))}


def raised_hands(hands, dy):
    g = blank()
    for side, height in enumerate(hands):
        for x, y in HANDS.get(height, ()):
            x = W - 1 - x if side else x
            if 0 <= y + dy < W:
                g[y + dy][x] = 'x'
    return auto_outline(g)


# Lying down: the standing frame turned a quarter left (head behind), then moved so it rests on
# the ground line (row 30).
LIE_SHIFT = (-1, 4)


def lie_down(g, dy):
    turned = [[g[x][W - 1 - y] for x in range(W)] for y in range(W)]
    return shift(turned, dx=LIE_SHIFT[0], dy=LIE_SHIFT[1] + dy)


def skirt(d):
    x0, x1 = {"s": (9, 22), "n": (9, 22), "se": (9, 21), "ne": (9, 21), "e": (11, 20)}[d]
    mid = (x0 + x1) // 2
    g = blank()
    for x in range(x0, x1 + 1): g[27][x] = 'b'
    g[27][x0 - 1] = g[27][x1 + 1] = 'o'
    for x in range(x0 - 1, x1 + 2): g[28][x] = 'b'
    g[28][x0 - 2] = g[28][x1 + 2] = 'o'
    for x in (x0 - 2, x0 - 1, mid, mid + 1, x1 + 1, x1 + 2): g[29][x] = 'o'
    return shade_right(g)

# ------------------------------------------------------------------ part builders (one frame)

class Frame:
    def __init__(self, d, anim, i, grip=False):
        """grip: both hands on a two-handed weapon (two_hand_grip), except while climbing.
        A west view (MIRROR_BASE) is drawn as its east twin (d) and flipped by finish();
        view is the direction asked for."""
        self.view = d
        self.mirrored = d in MIRROR_BASE
        self.hands_swapped = d in HAND_SWAPPED
        p = POSES_FOR.get((anim, d))
        d = VIEW_FOR.get(anim, MIRROR_BASE.get(d, d))
        grip = grip and anim != "climb"
        self.grip = grip
        if p is None:
            p = POSES_FOR.get((anim, d), (SIDE if d == "e" else FRONT)[anim])
        p = p[i]
        d = p["view"] or d
        self.d = d
        self.turn = p["turn"]
        self.bob = p["bob"]
        self.head_bob = p["head"]
        self.lean = p.get("lean", 0)
        self.squint = p["squint"]
        self.lie = p["lie"]
        self.anim = anim
        self.weapon_pose = p["weapon"]
        self.off_pose = p["off"]
        legs = legs_for(d, p)
        torso = TORSO[d]
        if grip:
            torso = two_hand_grip(torso, d, self.hands_swapped)
        elif d == "e":
            torso = over(torso, side_arm(p["arm"]))
        else:
            for (cols, outline), length, up in zip(FRONT_ARMS[d], (p["al"], p["ar"]), p["hands"]):
                torso = set_arm_length(torso, cols, outline, length, raised=up > 0)
        self.torso = shift(torso, dx=self.lean, dy=self.bob)   # running leans the upper body forward
        self.head = shift(HEAD[d], dx=self.lean, dy=self.head_bob + HEAD_DROP)
        # hands raised above the head (climbing) are skin, so they belong to the body
        self.hands = raised_hands(p.get("hands", (0, 0)), self.head_bob + HEAD_DROP)
        # legs only show below the torso (keeps trousers/boots off a bare chest)
        self.legs = [[('.' if self.torso[y][x] != '.' else legs[y][x]) for x in range(W)] for y in range(W)]
        # a turned rolling frame is moved up or down so the ball rests on the ground (row 30)
        self.turn_drop = 0
        if self.turn:
            whole = roll_turn(over(over(over(self.legs, self.torso), self.head), self.hands), self.turn)
            bottom = max(y for y in range(W) if any(ch != '.' for ch in whole[y]))
            self.turn_drop = GROUND_ROW - bottom

    def finish(self, g):
        """Applied to every part's finished grid: lays it down for lying frames, turns it for
        rolling ones, and flips it for the west views."""
        g = g if self.lie is None else lie_down(g, self.lie)
        g = shift(roll_turn(g, self.turn), dy=self.turn_drop) if self.turn else g
        return self.flip(g)

    def flip(self, g):
        """g mirrored left to right in the west views (any grid size, the frame centred)."""
        return [row[::-1] for row in g] if self.mirrored else g

    # body: everything in skin
    def body(self):
        lab = over(over(over(self.legs, self.torso), self.head), self.hands)
        g = blank()
        for y in range(W):
            for x in range(W):
                ch = lab[y][x]
                if ch == 'o': g[y][x] = 'o'
                elif ch != '.': g[y][x] = 'b'
        g = shade_right(g)
        for y in range(W):
            for x in range(W):
                if self.head[y][x] == 'k': g[y][x] = 'A'
                if self.head[y][x] == 'm': g[y][x] = 'D'
        return g

    def hair(self, style):
        lab = self.head
        lab = over(lab, shift(hair_overlay(self.d, style), dx=self.lean, dy=self.head_bob + HEAD_DROP))
        g = blank()
        for y in range(W):
            for x in range(W):
                if lab[y][x] == 'h': g[y][x] = 'b'
                elif lab[y][x] == 'l': g[y][x] = 'A'
        g = outline_from(lab, lambda ch: ch in 'hl', g)
        g = shade_right(g)
        return g

    def eyes(self, style):
        g = blank()
        for (x, y, w, outer) in EYES[self.d]:
            x += self.lean
            y += self.head_bob + HEAD_DROP
            inner = 1 if outer < 0 else -1
            if style == "closed" or self.squint:
                for i in range(w): g[y + 1][x + i] = 'e'
                continue
            for yy in (y, y + 1):
                for i in range(w): g[yy][x + i] = 'e'
            if style == "lashes":
                g[y][x - 1 if outer < 0 else x + w] = 'e'
            if style == "glint":
                g[y][x] = 'w'
            if style == "angry":
                # 3px brow sloping down toward the nose
                if outer < 0:
                    pts = ((x - 1, y - 2), (x, y - 2), (x + w - 1, y - 1))
                else:
                    pts = ((x + w, y - 2), (x + w - 1, y - 2), (x, y - 1))
                for (bx, by) in pts: g[by][bx] = 'e'
        return g

    def top(self, style):
        lab = self.torso
        g = blank()
        for y in range(W):
            for x in range(W):
                ch = lab[y][x]
                row = y - (20 + self.bob)
                if style == "tunic":
                    m = {'c': 'b', 'u': 'b', 'f': 'b', 'q': 'b', 'r': 'b', 'j': 'b', 'P': 'b', 't': 'b',
                         'L': 'S', 'b': 'L', 'y': 'Y', 'o': 'o'}
                elif style == "tee":
                    m = {'c': 'b', 'u': 'b', 'q': 'b', 'v': 'b', 'j': 'b', 'P': 'b', 't': 'b', 'L': 'S',
                         'b': 'b', 'y': 'b', 'o': 'o'}
                elif style == "dress_shirt":
                    m = {'c': 'b', 'u': 'b', 'f': 'b', 't': 'b', 'P': 'b', 'L': 'S', 'b': 'b', 'y': 'b',
                         'q': 'A', 'r': 'A', 'j': 'D', 'o': 'o'}
                elif style == "tank_top":
                    m = {'t': 'b'} if row == 0 else {'c': 'b', 'q': 'b', 'v': 'b', 'j': 'b', 'P': 'b',
                                                      'b': 'b', 'y': 'b', 't': 'b'}
                else:  # no_shirt: arm lines + nipples in the top colour
                    m = {'P': 'b', 'L': 'o'}
                if ch in m:
                    g[y][x] = m[ch]
        if style == "tank_top":
            g = auto_outline(g)
            for y in range(W):
                for x in range(W):
                    if g[y][x] == 'o' and lab[y][x] in '.n':
                        g[y][x] = '.'
        if style == "tee":   # sleeves end above the forearm: keep the outline of the arm
            g = outline_from(lab, lambda ch: ch in 'cuqvjPtLby', g)
        if style != "no_shirt":
            g = shade_right(g)
            if style == "dress_shirt":
                for y in range(W):
                    for x in range(W):
                        if lab[y][x] in 'qr': g[y][x] = 'A'
                        if lab[y][x] == 'j': g[y][x] = 'D'
        return g

    def bottoms(self, style):
        if style == "skirt":
            return shift(skirt(self.d), dy=self.bob)
        g = blank()
        for y in range(W):
            for x in range(W):
                if self.legs[y][x] in 'pC': g[y][x] = 'b'
        g = outline_from(self.legs, lambda ch: ch in 'pC', g)
        return shade_right(g)

    def footwear(self, style):
        lab = self.legs
        g = blank()
        for y in range(W):
            for x in range(W):
                if lab[y][x] == 'F': g[y][x] = 'b'
                if style == "tall_boots" and lab[y][x] == 'C': g[y][x] = 'A'
        fill = (lambda ch: ch in 'FC') if style == "tall_boots" else (lambda ch: ch == 'F')
        g = outline_from(lab, fill, g)
        # diagonal bottom corners of the sole
        for y in range(W - 1):
            for x in range(W):
                if lab[y][x] == 'o' and g[y][x] == '.' and y > 0 and any(
                        0 <= x + d < W and g[y - 1][x + d] == 'b' for d in (-1, 1)) and lab[y - 1][x] == 'o':
                    g[y][x] = 'o'
        if style == "tall_boots":   # line above the cuff
            for y in range(1, W):
                for x in range(W):
                    if lab[y][x] == 'C' and lab[y - 1][x] == 'p':
                        g[y - 1][x] = 'o'
        g = shade_right(g)
        if style == "tall_boots":
            for y in range(W):
                for x in range(W):
                    if lab[y][x] == 'C': g[y][x] = 'A'
        if style == "slippers":   # soft trim along the top row of each foot
            for y in range(1, W):
                for x in range(W):
                    if lab[y][x] == 'F' and lab[y - 1][x] != 'F' and g[y][x] in 'bS':
                        g[y][x] = 'A'
        return g


# ------------------------------------------------------------------ sheets

PARTS = {
    "body/body": lambda f: f.body(),
    **{f"hair/{n}": (lambda n: lambda f: f.hair(n))(n) for n in ("short", "classic", "long", "spiky")},
    **{f"eyes/{n}": (lambda n: lambda f: f.eyes(n))(n) for n in ("plain", "lashes", "glint", "angry", "closed")},
    **{f"tops/{n}": (lambda n: lambda f: f.top(n))(n) for n in ("tunic", "tee", "dress_shirt", "tank_top", "no_shirt")},
    **{f"bottoms/{n}": (lambda n: lambda f: f.bottoms(n))(n) for n in ("trousers", "skirt")},
    **{f"footwear/{n}": (lambda n: lambda f: f.footwear(n))(n) for n in ("boots", "tall_boots", "slippers")},
}


def frames(grip=False):
    for r, d in enumerate(DIRS):
        for anim, start, n in ANIMS:
            for i in range(n):
                yield r, start + i, Frame(d, anim, i, grip)


def part_file(key, variant=""):
    """The file of a part sheet, from its key ("hair/classic"), under the parts folder:
    every art file is named type_subject_variant (Documentation/ArtAssets.md), so
    "hair/char_hair_classic.png", and the body "body/char_body.png". variant: "grip" for the
    sheet with both hands on a two-handed weapon ("body/char_body_grip.png")."""
    folder, name = key.split("/")
    stem = "char_body" if folder == name == "body" else f"char_{folder}_{name}"
    return f"{folder}/{stem}{'_' + variant if variant else ''}.png"


def render(parts, grip=False):
    """Every sheet of parts ({key: function(frame) -> grid}) as images."""
    sheets = {k: Image.new("RGBA", (COLS * W, len(DIRS) * W), (0, 0, 0, 0)) for k in parts}
    for r, col, fr in frames(grip):
        for name, fn in parts.items():
            g = fr.finish(fn(fr))
            px = sheets[name].load()
            for y in range(W):
                for x in range(W):
                    if g[y][x] != '.':
                        px[col * W + x, r * W + y] = KEY[g[y][x]]
    return sheets


def grip_variants(parts, sheets):
    """The sheets of parts with both hands on a two-handed weapon (Frame grip), for the parts
    that look different that way (the arms show in them): {key: image}."""
    grip = render(parts, grip=True)
    return {k: im for k, im in grip.items() if im.tobytes() != sheets[k].tobytes()}


def build(root=ROOT):
    sheets = render(PARTS)
    for name, im in sheets.items():
        art_lock.save(im, f"{root}/{part_file(name)}")
    for name, im in grip_variants(PARTS, sheets).items():
        art_lock.save(im, f"{root}/{part_file(name, 'grip')}")
    return sheets


if __name__ == "__main__":
    build()
    print(f"Part sheets written to {ROOT}")
