"""Builds every character customization part as an animation sheet.

Run from anywhere:  python tools/sprite_gen/build_parts.py
Overwrites assets/sprites/characters/parts/<slot>/<id>.png. See Documentation/CharacterArt.md.


Sheet layout (every part PNG): 11 columns x 5 rows of 32x32 frames.
  columns: 0 idle | 1-4 walk | 5-10 run
  rows:    0 S | 1 SE | 2 E | 3 NE | 4 N   (SW, W, NW are mirrored in the engine)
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
import os

PROJECT = Path(__file__).resolve().parents[2]
ROOT = str(PROJECT / "assets" / "sprites" / "characters" / "parts")
W = 32
DIRS = ["s", "se", "e", "ne", "n"]
COLS = 11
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

# eyes: (x, y, width, outer side -1 left / +1 right)
EYES = {"s": [(10, 15, 2, -1), (20, 15, 2, 1)], "se": [(12, 15, 2, -1), (21, 15, 2, 1)],
        "e": [(19, 15, 2, -1)], "ne": [], "n": []}


def hair_overlay(d, style):
    """Edits on top of the head labels for long / spiky hair."""
    g = blank()
    def put(y, x, ch): g[y][x] = ch
    if style == "long":
        left = d in ("s", "se", "n")
        if left or d == "n":
            for y in range(14, 23):
                put(y, 5, 'o'); put(y, 6, 'h')
            for y in list(range(14, 17)) + list(range(20, 23)):
                put(y, 7, 'h')
            put(23, 6, 'o')
        if d in ("s", "n"):
            for y in range(14, 23):
                put(y, 26, 'o'); put(y, 25, 'h')
            for y in list(range(14, 17)) + list(range(20, 23)):
                put(y, 24, 'h')
            put(23, 25, 'o')
        if d == "s":   # side-swept fringe (as on the locked front)
            put(12, 11, 'h'); put(12, 12, 'h'); put(12, 18, 's'); put(12, 19, 's'); put(12, 20, 's')
        if d == "se":
            for y in range(14, 23):
                put(y, 26, 'o'); put(y, 25, 'h')
            put(23, 25, 'o')
        if d == "e":
            for y in range(14, 23):
                put(y, 7, 'o')
                for x in range(8, 12): put(y, x, 'h')
                if y >= 17: put(y, 12, 'o')
            for x in range(7, 13): put(23, x, 'o')
        if d in ("ne", "n"):
            lo, hi = (8, 21) if d == "ne" else (7, 24)
            for y in range(17, 23):
                put(y, lo - 1, 'o'); put(y, hi + 1, 'o')
                for x in range(lo, hi + 1): put(y, x, 'h')
            for x in range(lo, hi + 1): put(23, x, 'o')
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
FRONT_ARMS = {"s": [((9, 8), 7), ((22, 23), 24)], "n": [((9, 8), 7), ((22, 23), 24)],
              "se": [((9, 8), 7), ((22,), 23)], "ne": [((9, 8), 7), ((22,), 23)]}


def set_arm_length(g, cols, outline, d):
    """Moves the hand up (d<0, arm shorter) or down (d>0, longer). cols[0] is the inner column."""
    g = [r[:] for r in g]
    hand = 24 + d
    for y in range(22, 27):
        if y < hand: inner = rest = 'f'; edge = 'o'
        elif y == hand: inner = rest = 'x'; edge = 'o'
        elif y == hand + 1: inner = rest = edge = 'o'
        else: inner, rest, edge = 'o', ('o' if y == 26 == hand + 2 else '.'), '.'
        g[y][cols[0]] = inner
        for x in cols[1:]: g[y][x] = rest
        g[y][outline] = edge
    return g


# ------------------------------------------------------------------ legs

def leg(hip_x, foot_x, lift, width, toe):
    """Returns a grid with one leg. hip_x/foot_x = leftmost interior column at top/bottom.
    toe: -1 extends foot left, +1 right, 0 none."""
    g = blank()
    top, bottom = 25, 30 - lift          # bottom = outline row
    last = bottom - 1
    interior = set()
    for y in range(top, bottom):
        t = (y - top) / max(1, last - top)
        x0 = round(hip_x + (foot_x - hip_x) * t)
        for x in range(x0, x0 + width):
            lab = 'F' if y >= bottom - 2 else ('C' if y == bottom - 3 else 'p')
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
# front-type: (lift_left, lift_right, bob, arm_left, arm_right); arm < 0 = hand up (shorter)
FRONT = {"idle": [(0, 0, 0, 0, 0)],
         "walk": [(1, 0, -1, 1, -1), (0, 0, 0, 0, 0), (0, 1, -1, -1, 1), (0, 0, 0, 0, 0)],
         "run": [(2, 0, -1, 1, -2), (1, 0, 0, 0, -1), (0, 1, 0, -1, 0),
                 (0, 2, -1, -2, 1), (0, 1, 0, -1, 0), (1, 0, 0, 0, -1)]}
# side: (near_foot_x, near_lift, far_foot_x, far_lift, bob, arm_pose, head_lean); both hips at x=14
SIDE = {"idle": [(15, 0, 13, 0, 0, 0, 0)],
        "walk": [(16, 0, 12, 0, 0, -1, 0), (14, 0, 15, 1, -1, 0, 0),
                 (12, 0, 16, 0, 0, 1, 0), (15, 1, 13, 0, -1, 0, 0)],
        "run": [(18, 0, 10, 1, 0, -2, 1), (15, 0, 12, 2, 0, -1, 1), (11, 1, 17, 2, -1, 1, 1),
                (10, 1, 18, 0, 0, 2, 1), (12, 2, 15, 0, 0, 1, 1), (17, 2, 11, 1, -1, -1, 1)]}
ANIMS = [("idle", 0), ("walk", 1), ("run", 5)]


def legs_for(d, anim, i):
    """Returns (legs grid, bob, arm pose, head lean)."""
    if d == "e":
        nf, nl, ff, fl, bob, arm, lean = SIDE[anim][i]
        g = over(leg(14, ff, fl, 3, 1), leg(14, nf, nl, 3, 1))
        return g, bob, arm, lean
    ll, lr, bob, al, ar = FRONT[anim][i]
    if d in ("s", "n"):
        left, right = leg(10, 10, ll, 4, -1), leg(18, 18, lr, 4, 1)
    else:  # 3/4 views: both feet point right; lifted foot steps forward 1px
        left = leg(10, 10 + (1 if ll else 0), ll, 4, 1)
        right = leg(17, 17 + (1 if lr else 0), lr, 4, 1)
    return over(left, right), bob, (al, ar), 0


def skirt(d):
    x0, x1 = {"s": (8, 23), "n": (8, 23), "se": (8, 22), "ne": (8, 22), "e": (10, 20)}[d]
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
    def __init__(self, d, anim, i):
        self.d = d
        legs, bob, arm, lean = legs_for(d, anim, i)
        self.bob = bob
        self.lean = lean
        self.legs = legs
        torso = TORSO[d]
        if d == "e":
            torso = over(torso, side_arm(arm))
        else:
            for (cols, outline), length in zip(FRONT_ARMS[d], arm):
                torso = set_arm_length(torso, cols, outline, length)
        self.torso = shift(torso, dx=lean, dy=bob)   # running leans the upper body forward
        self.head = shift(HEAD[d], dx=lean, dy=bob)
        # legs only show below the torso (keeps trousers/boots off a bare chest)
        self.legs = [[('.' if self.torso[y][x] != '.' else legs[y][x]) for x in range(W)] for y in range(W)]

    # body: everything in skin
    def body(self):
        lab = over(over(self.legs, self.torso), self.head)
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
        if style != "short":
            lab = over(lab, shift(hair_overlay(self.d, style), dx=self.lean, dy=self.bob))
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
            y += self.bob
            inner = 1 if outer < 0 else -1
            if style == "closed":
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
    **{f"hair/{n}": (lambda n: lambda f: f.hair(n))(n) for n in ("short", "long", "spiky")},
    **{f"eyes/{n}": (lambda n: lambda f: f.eyes(n))(n) for n in ("plain", "lashes", "glint", "angry", "closed")},
    **{f"tops/{n}": (lambda n: lambda f: f.top(n))(n) for n in ("tunic", "tee", "dress_shirt", "tank_top", "no_shirt")},
    **{f"bottoms/{n}": (lambda n: lambda f: f.bottoms(n))(n) for n in ("trousers", "skirt")},
    **{f"footwear/{n}": (lambda n: lambda f: f.footwear(n))(n) for n in ("boots", "tall_boots", "slippers")},
}


def frames():
    for r, d in enumerate(DIRS):
        for anim, start in ANIMS:
            n = {"idle": 1, "walk": 4, "run": 6}[anim]
            for i in range(n):
                yield r, start + i, Frame(d, anim, i)


def build(root=ROOT):
    sheets = {k: Image.new("RGBA", (COLS * W, len(DIRS) * W), (0, 0, 0, 0)) for k in PARTS}
    for r, col, fr in frames():
        for name, fn in PARTS.items():
            g = fn(fr)
            px = sheets[name].load()
            for y in range(W):
                for x in range(W):
                    if g[y][x] != '.':
                        px[col * W + x, r * W + y] = KEY[g[y][x]]
    for name, im in sheets.items():
        p = f"{root}/{name}.png"
        os.makedirs(os.path.dirname(p), exist_ok=True)
        im.save(p)
    return sheets


if __name__ == "__main__":
    build()
    print(f"Part sheets written to {ROOT}")
