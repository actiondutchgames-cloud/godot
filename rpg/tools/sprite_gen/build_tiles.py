"""Builds the world tiles: grass, dark grass, dirt paths, water, stairs, cliff faces, trees,
houses, fences and bridges.

Run from anywhere:  python tools/sprite_gen/build_tiles.py
Overwrites, in assets/sprites/tiles/:
  tile_ground.png           32x32 ground tiles (grass and dark grass with their variants,
                       the 47 dirt path tiles and the 47 dark grass edge tiles)
  tile_water.png            the 47 water tiles (sunken water with earth banks), each with
                       WATER_FRAMES ripple frames side by side
  tile_grass_sway.png       the decorated grass tiles (tall grass, flowers), each with its
                       sway frames side by side
  ground_tileset.tres  the Godot TileSet for tile_ground.png, tile_water.png and tile_grass_sway.png, with terrains
                       set up so Godot's terrain painting picks the right edge tile
                       by itself (water tiles animate their ripples, decorated grass
                       sways now and then)
  tile_stairs.png           stone stairs for the four ramp directions (32x48 each)
  tile_cliff.png            the front face of a raised block, one 32x16 segment per level
                       (top, middle, one-level and bottom segments, each with and
                       without its open ends), and the rims around a raised top
and in assets/sprites/world/:
  prop_trees.png            a leafy tree and a pine (64x80 each)
  prop_tree_shadow.png      the soft shadow under a tree
  prop_house.png            house walls, wall top, indoor floor, roof and door
  prop_fence.png            fence post, rails and gate panel
  prop_bridge.png           an east-west bridge deck: west end, middle, east end (32x32 each)
Used in Godot by TerrainPainter (scripts/world/), TreeProp, the door and gate views and
the Gym. See
Documentation/WorldArt.md for the tile layout and how to add tiles.
"""
import math
from pathlib import Path
import random

from PIL import Image
import art_lock

PROJECT = Path(__file__).resolve().parents[2]
TILES_OUT = PROJECT / "assets" / "sprites" / "tiles"
WORLD_OUT = PROJECT / "assets" / "sprites" / "world"
TILE = 32
ATLAS_COLUMNS = 8
CLEAR = (0, 0, 0, 0)


def hex_color(text, alpha=255):
    text = text.lstrip("#")
    return (int(text[0:2], 16), int(text[2:4], 16), int(text[4:6], 16), alpha)


def tones(base, shadow, accent, detail):
    return {"base": hex_color(base), "shadow": hex_color(shadow),
            "accent": hex_color(accent), "detail": hex_color(detail)}


# Environment colour sets (ArtStyle.md -> "Environment colours"). The ground is a little
# softer and less saturated than clothes, so characters stand out against it.
GRASS = tones("#6aa945", "#538f3c", "#a3c75a", "#3b7244")
DARK_GRASS = tones("#4b8a45", "#3d763f", "#63a050", "#2d5a3a")
DIRT = tones("#eda76a", "#cf874f", "#fdc58d", "#a3603c")
# The sand round a raised top is the path's dirt.
SAND = DIRT
STONE = tones("#b6ae9e", "#918a7c", "#d2cbbb", "#6c665c")
CLIFF = tones("#b46a5a", "#8f5056", "#cb8a6e", "#5c3039")
BARK = tones("#7a5234", "#5c3a22", "#9a6a40", "#3f2616")
LEAVES = tones("#4f9446", "#3b7639", "#6fb35a", "#2a5a2e")
PINE = tones("#3d7c52", "#2d6142", "#59a065", "#1f4733")
WATER = tones("#5f9fc6", "#4a82af", "#9fd0e6", "#3a6a94")
OUTLINE = hex_color("#23233d")
FLOWER_WHITE = (hex_color("#fffbf0"), hex_color("#d8d0c0"))
FLOWER_PINK = (hex_color("#e8909c"), hex_color("#bd6878"))
FLOWER_BLUE = (hex_color("#8fa8e0"), hex_color("#6680bf"))
FLOWER_CENTRE = hex_color("#eac45c")
SHADOW = (0x23, 0x23, 0x3d, 80)

# Neighbour bits of the 47 edge tiles: set when the neighbour has the same terrain.
N, NE, E, SE, S, SW, W, NW = 1, 2, 4, 8, 16, 32, 64, 128
# Godot's names for the same neighbours (TileSet.CellNeighbor), for the .tres.
PEERING_NAMES = {N: "top_side", NE: "top_right_corner", E: "right_side",
                 SE: "bottom_right_corner", S: "bottom_side", SW: "bottom_left_corner",
                 W: "left_side", NW: "top_left_corner"}
# Terrains in ground_tileset.tres. GymLayout uses the same numbers.
TERRAIN_GRASS, TERRAIN_PATH, TERRAIN_DARK_GRASS, TERRAIN_WATER = 0, 1, 2, 3
TERRAIN_INFO = [("Grass", "#6aa945"), ("Dirt path", "#eda76a"), ("Dark grass", "#4b8a45"),
                ("Water", "#5f9fc6")]
# Atlas sources in ground_tileset.tres: tile_ground.png, then tile_water.png.
SOURCE_GROUND, SOURCE_WATER, SOURCE_SWAY = 0, 1, 2
# How often painting picks each full grass tile (Godot's tile probability).
PLAIN_PROBABILITY = 1.0
DECORATION_PROBABILITY = 0.06
# How far the grass reaches into a path or dark grass tile on a side it borders, in pixels.
FRINGE_DEPTH = 5
# Same-length bumps along a fringe; the ends stay 0 so neighbouring tiles join up.
FRINGE_WOBBLE = [0, 0, 1, 1, 0, -1, -1, 0, 0, 1, 2, 1, 0, 0, -1, 0,
                 0, 1, 1, 0, -1, -1, -1, 0, 1, 1, 0, 0, -1, 0, 0, 0]


class Canvas:
    """A small RGBA image with pixel helpers. Writes outside it are ignored."""

    def __init__(self, width, height, fill=CLEAR):
        self.image = Image.new("RGBA", (width, height), fill)
        self.width, self.height = width, height

    def put(self, x, y, color):
        if 0 <= x < self.width and 0 <= y < self.height:
            self.image.putpixel((x, y), color)

    def get(self, x, y):
        if 0 <= x < self.width and 0 <= y < self.height:
            return self.image.getpixel((x, y))
        return CLEAR

    def rect(self, x, y, w, h, color):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.put(xx, yy, color)

    def stamp(self, x, y, pattern, colors):
        """Draws a text pattern: each character maps to a colour in colors, '.' is skipped."""
        for dy, row in enumerate(pattern):
            for dx, ch in enumerate(row):
                if ch in colors:
                    self.put(x + dx, y + dy, colors[ch])


# ---------------------------------------------------------------- ground textures

TUFT_SHAPES = [["x.x", ".x."], ["x...x", ".x.x."], ["x.x.x", ".x.x."]]


def scatter(rng, count, size, margin, keep_out=()):
    """Returns up to count points spread over a square, at least 4 px apart and not in keep_out."""
    points = []
    for _ in range(count * 20):
        if len(points) == count:
            break
        x = rng.randint(margin, TILE - margin - size[0])
        y = rng.randint(margin, TILE - margin - size[1])
        if all(abs(x - px) > size[0] + 1 or abs(y - py) > size[1] + 1 for px, py in points + list(keep_out)):
            points.append((x, y))
    return points


def grass_texture(colors, seed, tufts=7):
    """Plain grass: the base colour with small V-shaped tufts in the shadow tone, a lit
    pixel on the left of some (light from the left). Nothing touches the tile's edge."""
    rng = random.Random(seed)
    canvas = Canvas(TILE, TILE, colors["base"])
    for x, y in scatter(rng, tufts, (5, 2), 2):
        shape = rng.choice(TUFT_SHAPES)
        canvas.stamp(x, y, shape, {"x": colors["shadow"]})
        if rng.random() < 0.5:
            canvas.put(x, y - 1, colors["accent"])
    return canvas


STRANDS = [
    ".x...x.",
    ".x..x..",
    "x.x.x.x",
    ".xx.xx.",
    "..xxx..",
]


def _lean_shift(lean, row, rows):
    """How far row (0 at the top) of something rows tall moves when it leans by lean px
    at the top: the most at the top, nothing at the root."""
    return round(lean * (rows - 1 - row) / (rows - 1))


def add_strands(canvas, colors, x, y, lean=0):
    """A clump of tall grass blades sticking up, dark with lit tips on the left blades.
    lean bends the tips that many pixels to the right (a gust of wind)."""
    rows = len(STRANDS)
    for row, pattern in enumerate(STRANDS):
        canvas.stamp(x + _lean_shift(lean, row, rows), y + row, [pattern], {"x": colors["detail"]})
    canvas.put(x + 1 + _lean_shift(lean, 0, rows), y, colors["accent"])
    canvas.put(x + _lean_shift(lean, 2, rows), y + 2, colors["accent"])


FLOWER = [".p.", "pcq", ".q."]


def add_flower(canvas, colors, petals, x, y, lean=0):
    """A small flower: a plus of petals (shadow tone on the right and bottom), gold middle,
    a stem and a leaf below. With any lean the head nods one pixel to the right."""
    light, dark = petals
    canvas.stamp(x + min(lean, 1), y, FLOWER, {"p": light, "q": dark, "c": FLOWER_CENTRE})
    canvas.put(x + 1, y + 3, colors["detail"])
    canvas.put(x + 1, y + 4, colors["detail"])
    canvas.put(x + 2, y + 4, colors["shadow"])


def grass_set(colors, seed, lean=0):
    """The full grass tiles of one colour: two plain, then the decorated ones (tall grass
    and flowers), leaning by lean pixels (see SWAY_LEANS)."""
    plain = [grass_texture(colors, seed + i) for i in range(2)]
    strands = grass_texture(colors, seed + 10, tufts=4)
    add_strands(strands, colors, 6, 9, lean)
    add_strands(strands, colors, 19, 19, lean)
    one_flower = grass_texture(colors, seed + 11, tufts=5)
    add_flower(one_flower, colors, FLOWER_WHITE, 14, 12, lean)
    two_flowers = grass_texture(colors, seed + 12, tufts=4)
    add_flower(two_flowers, colors, FLOWER_WHITE, 8, 8, lean)
    add_flower(two_flowers, colors, FLOWER_PINK, 20, 18, lean)
    pink_flower = grass_texture(colors, seed + 13, tufts=5)
    add_flower(pink_flower, colors, FLOWER_PINK, 17, 10, lean)
    blue_flower = grass_texture(colors, seed + 14, tufts=5)
    add_flower(blue_flower, colors, FLOWER_BLUE, 9, 17, lean)
    strands_flower = grass_texture(colors, seed + 15, tufts=4)
    add_strands(strands_flower, colors, 18, 7, lean)
    add_flower(strands_flower, colors, FLOWER_WHITE, 8, 19, lean)
    decorated = [strands, one_flower, two_flowers, pink_flower, blue_flower, strands_flower]
    return plain, decorated


PEBBLES = [["ab", "bb"], ["ab"], ["a", "b"]]


def dirt_texture(seed, pebbles=5):
    """Packed dirt: the base colour with a few pebbles (lit top-left) and specks."""
    rng = random.Random(seed)
    canvas = Canvas(TILE, TILE, DIRT["base"])
    for x, y in scatter(rng, pebbles, (2, 2), 3):
        canvas.stamp(x, y, rng.choice(PEBBLES), {"a": DIRT["accent"], "b": DIRT["shadow"]})
    for x, y in scatter(rng, 6, (1, 1), 2):
        canvas.put(x, y, DIRT["shadow"])
    return canvas


# ---------------------------------------------------------------- 47 edge tiles

def reduce_mask(mask):
    """Drops a corner bit unless both sides next to it are set: then it can't show."""
    for corner, side_a, side_b in ((NE, N, E), (SE, S, E), (SW, S, W), (NW, N, W)):
        if not (mask & side_a and mask & side_b):
            mask &= ~corner
    return mask


EDGE_MASKS = sorted({reduce_mask(m) for m in range(256)})
assert len(EDGE_MASKS) == 47


def fringe_cover(mask, x, y):
    """True if pixel (x, y) of an edge tile is covered by the neighbouring terrain's fringe."""
    px, py = x + 0.5, y + 0.5
    depth_n = FRINGE_DEPTH + FRINGE_WOBBLE[x]
    depth_s = FRINGE_DEPTH + FRINGE_WOBBLE[31 - x]
    depth_w = FRINGE_DEPTH + FRINGE_WOBBLE[31 - y]
    depth_e = FRINGE_DEPTH + FRINGE_WOBBLE[y]
    open_n, open_s, open_w, open_e = not mask & N, not mask & S, not mask & W, not mask & E
    if (open_n and y < depth_n) or (open_s and 31 - y < depth_s):
        return True
    if (open_w and x < depth_w) or (open_e and 31 - x < depth_e):
        return True
    # Outer corners (both sides open): round off the inside of the corner.
    radius = 4.0
    reach = FRINGE_DEPTH + radius
    for open_a, open_b, cx, cy in ((open_n, open_w, reach, reach), (open_n, open_e, TILE - reach, reach),
                                   (open_s, open_w, reach, TILE - reach), (open_s, open_e, TILE - reach, TILE - reach)):
        in_corner = (px < cx if cx < 16 else px > cx) and (py < cy if cy < 16 else py > cy)
        if open_a and open_b and in_corner and (px - cx) ** 2 + (py - cy) ** 2 > radius ** 2:
            return True
    # Inner corners (both sides closed, the diagonal open): a quarter circle of fringe.
    inner = FRINGE_DEPTH + 0.5
    for corner, side_a, side_b, cx, cy in ((NW, N, W, 0, 0), (NE, N, E, TILE, 0),
                                           (SW, S, W, 0, TILE), (SE, S, E, TILE, TILE)):
        if mask & side_a and mask & side_b and not mask & corner:
            if (px - cx) ** 2 + (py - cy) ** 2 < inner ** 2:
                return True
    return False


def fringe_grid(mask):
    """Returns covered(x, y): True where the fringe covers pixel (x, y) of an edge tile.
    Outside the tile it's False."""
    cover = [[fringe_cover(mask, x, y) for x in range(TILE)] for y in range(TILE)]

    def covered(x, y):
        if 0 <= x < TILE and 0 <= y < TILE:
            return cover[y][x]
        return False
    return covered


def edge_tile(mask, inner, outer, style):
    """One of the 47 edge tiles: the inner terrain (inner canvas) with the outer terrain's
    fringe on every side (and corner) whose neighbour is a different terrain. style
    (EDGE_STYLES) gives the edge colours: the fringe is lit along its top edge and shaded
    along its underside, the inner terrain gets a dark line where the two meet (none if
    inner_edge is None: the inner canvas draws its own), and a few blade tips poke out of
    the fringe."""
    canvas = Canvas(TILE, TILE)
    covered = fringe_grid(mask)

    for y in range(TILE):
        for x in range(TILE):
            if covered(x, y):
                color = outer.get(x, y)
                if not covered(x, y + 1) and y + 1 < TILE:
                    color = style["fringe_bottom"]   # underside of the fringe: shaded
                elif not covered(x, y - 1) and y > 0:
                    color = style["fringe_top"]      # top edge of the fringe: lit
            else:
                color = inner.get(x, y)
                touches = any(covered(x + dx, y + dy) for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)))
                if touches and style["inner_edge"] is not None:
                    color = style["inner_edge"]      # where the fringe meets the inner terrain
            canvas.put(x, y, color)
    # Blade tips poking out of the fringe into the inner terrain, every few pixels.
    rng = random.Random(mask * 7 + style["seed"])
    for y in range(1, TILE - 1):
        for x in range(1, TILE - 1):
            if covered(x, y) or not covered(x, y - 1) or covered(x, y + 1):
                continue
            if rng.random() < 0.18:
                canvas.put(x, y, style["tip"])
    return canvas


EDGE_STYLES = {
    "path": {"fringe_top": GRASS["accent"], "fringe_bottom": GRASS["shadow"],
             "inner_edge": DIRT["shadow"], "tip": GRASS["shadow"], "seed": 1},
    "dark": {"fringe_top": GRASS["accent"], "fringe_bottom": GRASS["shadow"],
             "inner_edge": DARK_GRASS["detail"], "tip": DARK_GRASS["detail"], "seed": 2},
    # The water tile draws its own earth bank under the grass, so no inner edge line.
    "water": {"fringe_top": GRASS["accent"], "fringe_bottom": GRASS["shadow"],
              "inner_edge": None, "tip": GRASS["shadow"], "seed": 3},
}


# ---------------------------------------------------------------- water

# Ripple animation: frames per tile, and how long each shows (seconds).
WATER_FRAMES = 4
WATER_FRAME_DURATION = 0.3
# The water sits below the grass: under a bank on its north side the earth face shows
# this many pixels high (a quarter of a 16 px level); side banks show SIDE_BANK pixels.
BANK_HEIGHT = 4
SIDE_BANK = 2
# The bank's shadow on the water (light from the top left): rows below the north bank,
# columns beside the west bank.
BANK_SHADOW_ROWS = 2
BANK_SHADOW_COLUMNS = 1
# Ripples per tile, scattered from the tile's seed and kept off its edges so they never
# cut at a tile border. Each one runs through RIPPLE_STAGES from a random starting stage.
RIPPLE_COUNT = 6
# Pixels of each stage along the row, relative to the ripple's x: a short glint that
# widens, splits into two and is gone, so the water shimmers without moving.
RIPPLE_STAGES = [(0, 1), (-1, 0, 1, 2), (-2, -1, 2, 3), ()]
# Extra full water tiles with other ripples, so open water doesn't repeat every cell.
# Picked like the grass decorations, but as often as the plain one.
WATER_VARIANTS = 2
# Pebbles on the north bank face: x positions (repeating every tile) on its second row.
BANK_PEBBLES = (3, 11, 18, 26)


def _distance(covered, x, y, dx, dy, reach):
    """Steps from (x, y) toward (dx, dy) to the first fringe pixel, or None within reach."""
    for step in range(1, reach + 1):
        if covered(x + dx * step, y + dy * step):
            return step
    return None


def water_pool(mask, frame, seed):
    """The inside of a water tile, under the grass fringe: the earth bank where the grass
    stops (a face on the north side, the side we look at, thin ones east and west, a lip
    on the south), the bank's shadow on the water, and the water with its ripples (placed
    from seed, the same in every frame)."""
    covered = fringe_grid(mask)
    canvas = Canvas(TILE, TILE, WATER["base"])
    still = set()   # bank and shadow pixels: ripples stay off them
    for y in range(TILE):
        for x in range(TILE):
            if covered(x, y):
                continue
            up = _distance(covered, x, y, 0, -1, BANK_HEIGHT + BANK_SHADOW_ROWS)
            left = _distance(covered, x, y, -1, 0, SIDE_BANK + BANK_SHADOW_COLUMNS)
            right = _distance(covered, x, y, 1, 0, SIDE_BANK)
            down = _distance(covered, x, y, 0, 1, 1)
            color = None
            if up is not None and up <= BANK_HEIGHT:
                # North bank: the earth face we look at, shaded under the grass, a pebble or
                # two, and wet dark earth at the waterline.
                color = CLIFF["base"]
                if up == 1:
                    color = CLIFF["shadow"]
                elif up == 2 and x % TILE in BANK_PEBBLES:
                    color = CLIFF["accent"]
                elif up == BANK_HEIGHT:
                    color = CLIFF["detail"]
            elif left is not None and left <= SIDE_BANK:
                color = CLIFF["shadow"] if left == 1 else CLIFF["detail"]   # faces away from the light
            elif right is not None:
                color = CLIFF["accent"] if right == 1 else CLIFF["base"]    # faces the light
            elif down is not None:
                color = CLIFF["shadow"]                                     # the south lip
            elif up is not None or left is not None:
                color = WATER["shadow"]                                     # the bank's shadow
            if color is not None:
                canvas.put(x, y, color)
                still.add((x, y))
    rng = random.Random(seed)
    for rx, ry in scatter(rng, RIPPLE_COUNT, (6, 1), 3):
        phase = rng.randrange(len(RIPPLE_STAGES))
        for dx in RIPPLE_STAGES[(frame + phase) % len(RIPPLE_STAGES)]:
            x = rx + 2 + dx
            if (x, ry) not in still and not covered(x, ry):
                canvas.put(x, ry, WATER["accent"])
    return canvas


def build_water():
    """tile_water.png: the 47 water tiles and WATER_VARIANTS more full ones, two per row, each
    followed by its ripple frames. Returns it with the tile list for the TileSet, like
    build_ground()."""
    per_row = ATLAS_COLUMNS // WATER_FRAMES
    masks = EDGE_MASKS + [255] * WATER_VARIANTS
    rows = (len(masks) + per_row - 1) // per_row
    atlas = Canvas(TILE * ATLAS_COLUMNS, TILE * rows)
    tiles = []
    for index, mask in enumerate(masks):
        column, row = (index % per_row) * WATER_FRAMES, index // per_row
        outer = grass_texture(GRASS, 600 + index)
        for frame in range(WATER_FRAMES):
            canvas = edge_tile(mask, water_pool(mask, frame, 700 + index), outer, EDGE_STYLES["water"])
            atlas.image.paste(canvas.image, ((column + frame) * TILE, row * TILE))
        tiles.append((column, row, TERRAIN_WATER, mask, PLAIN_PROBABILITY))
    return atlas, tiles


# ---------------------------------------------------------------- swaying grass

GRASS_SEED, DARK_GRASS_SEED = 100, 200
# The decorated grass tiles (tall grass and flowers) sway now and then: a long still
# frame, then a quick lean to the right and back. Each tile starts at a random time, so
# they don't all move together. How far the tips lean in each frame, and for how long
# (seconds) it shows.
SWAY_LEANS = (0, 1, 2, 1)
SWAY_DURATIONS = (6.0, 0.15, 0.25, 0.15)


def build_sway():
    """tile_grass_sway.png: the decorated grass tiles, then the decorated dark grass ones, two
    per row, each followed by its sway frames (SWAY_LEANS). Returns it with the tile list
    for the TileSet, like build_ground()."""
    per_row = ATLAS_COLUMNS // len(SWAY_LEANS)
    sets = []
    for colors, seed, terrain in ((GRASS, GRASS_SEED, TERRAIN_GRASS), (DARK_GRASS, DARK_GRASS_SEED, TERRAIN_DARK_GRASS)):
        frames = [grass_set(colors, seed, lean)[1] for lean in SWAY_LEANS]
        sets += [(terrain, [frame[index] for frame in frames]) for index in range(len(frames[0]))]
    rows = (len(sets) + per_row - 1) // per_row
    atlas = Canvas(TILE * ATLAS_COLUMNS, TILE * rows)
    tiles = []
    for index, (terrain, frames) in enumerate(sets):
        column, row = (index % per_row) * len(SWAY_LEANS), index // per_row
        for frame, canvas in enumerate(frames):
            atlas.image.paste(canvas.image, ((column + frame) * TILE, row * TILE))
        tiles.append((column, row, terrain, None, DECORATION_PROBABILITY))
    return atlas, tiles


# ---------------------------------------------------------------- ground atlas

def build_ground():
    """Lays out tile_ground.png and returns it with the tile list for the TileSet:
    (column, row, terrain, mask or None for a full tile, probability)."""
    grass_plain, _ = grass_set(GRASS, GRASS_SEED)
    dark_plain, _ = grass_set(DARK_GRASS, DARK_GRASS_SEED)
    rows = 2 + 6 + 6
    atlas = Canvas(TILE * ATLAS_COLUMNS, TILE * rows)
    tiles = []

    def place(canvas, column, row, terrain, mask, probability):
        atlas.image.paste(canvas.image, (column * TILE, row * TILE))
        tiles.append((column, row, terrain, mask, probability))

    # Rows 0 and 1: full grass and full dark grass (two plain, six decorated).
    for row, (plain, terrain) in enumerate(((grass_plain, TERRAIN_GRASS), (dark_plain, TERRAIN_DARK_GRASS))):
        for column, canvas in enumerate(plain):
            place(canvas, column, row, terrain, None, PLAIN_PROBABILITY)
    # Rows 2-7: the 47 dirt path tiles (grass fringe), then a second full dirt tile.
    # Rows 8-13: the 47 dark grass tiles (light grass fringe), then a second full one.
    for first_row, terrain, inner_seed, style in ((2, TERRAIN_PATH, 300, "path"), (8, TERRAIN_DARK_GRASS, 400, "dark")):
        for index, mask in enumerate(EDGE_MASKS):
            if terrain == TERRAIN_PATH:
                inner = dirt_texture(inner_seed + index)
            else:
                inner = grass_texture(DARK_GRASS, inner_seed + index)
            outer = grass_texture(GRASS, 500 + index)
            canvas = edge_tile(mask, inner, outer, EDGE_STYLES[style])
            place(canvas, index % ATLAS_COLUMNS, first_row + index // ATLAS_COLUMNS, terrain, mask, PLAIN_PROBABILITY)
        spare = dirt_texture(inner_seed + 99, pebbles=8) if terrain == TERRAIN_PATH else grass_texture(DARK_GRASS, inner_seed + 99)
        place(spare, 7, first_row + 5, terrain, 255, PLAIN_PROBABILITY)
    return atlas, tiles


def tileset_text(ground_tiles, water_tiles, sway_tiles):
    """The ground_tileset.tres: three atlas sources (tile_ground.png; tile_water.png, whose tiles
    animate through their ripple frames together; tile_grass_sway.png, whose tiles sway now and
    then, each from a random start) and one terrain set (Match Corners and Sides) with
    four terrains. Full tiles have every peering bit set to their terrain; edge tiles have
    their terrain where the neighbour is the same and grass where it isn't."""
    lines = ['[gd_resource type="TileSet" load_steps=7 format=3]', "",
             '[ext_resource type="Texture2D" path="res://assets/sprites/tiles/tile_ground.png" id="1_ground"]',
             '[ext_resource type="Texture2D" path="res://assets/sprites/tiles/tile_water.png" id="2_water"]',
             '[ext_resource type="Texture2D" path="res://assets/sprites/tiles/tile_grass_sway.png" id="3_sway"]', ""]
    sources = (("ground", "1_ground", ground_tiles, (), False),
               ("water", "2_water", water_tiles, (WATER_FRAME_DURATION,) * WATER_FRAMES, False),
               ("sway", "3_sway", sway_tiles, SWAY_DURATIONS, True))
    for source_name, texture_id, tiles, durations, random_start in sources:
        lines += [f'[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_{source_name}"]',
                  f'texture = ExtResource("{texture_id}")',
                  "texture_region_size = Vector2i(32, 32)"]
        lines += _tile_lines(tiles, durations, random_start)
        lines.append("")
    lines += ["[resource]", "tile_size = Vector2i(32, 32)",
              "terrain_set_0/mode = 0"]
    for index, (name, color) in enumerate(TERRAIN_INFO):
        r, g, b, _ = hex_color(color)
        lines.append(f'terrain_set_0/terrain_{index}/name = "{name}"')
        lines.append(f"terrain_set_0/terrain_{index}/color = Color({r / 255:.3f}, {g / 255:.3f}, {b / 255:.3f}, 1)")
    lines.append(f'sources/{SOURCE_GROUND} = SubResource("TileSetAtlasSource_ground")')
    lines.append(f'sources/{SOURCE_WATER} = SubResource("TileSetAtlasSource_water")')
    lines.append(f'sources/{SOURCE_SWAY} = SubResource("TileSetAtlasSource_sway")')
    return "\n".join(lines) + "\n"


def _tile_lines(tiles, durations, random_start):
    """The .tres lines of one atlas source's tiles: animation (one frame per duration,
    laid out to the right of the tile; random_start gives each tile on the map its own
    start time), probability, terrain and peering bits."""
    lines = []
    for column, row, terrain, mask, probability in tiles:
        if random_start:
            lines.append(f"{column}:{row}/animation_mode = 1")
        for frame, duration in enumerate(durations):
            lines.append(f"{column}:{row}/animation_frame_{frame}/duration = {duration}")
        key = f"{column}:{row}/0"
        lines.append(f"{key} = 0")
        if probability != 1.0:
            lines.append(f"{key}/probability = {probability}")
        lines.append(f"{key}/terrain_set = 0")
        lines.append(f"{key}/terrain = {terrain}")
        full = 255 if mask is None else mask
        for bit, name in PEERING_NAMES.items():
            value = terrain if full & bit else TERRAIN_GRASS
            lines.append(f"{key}/terrains_peering_bit/{name} = {value}")
    return lines


# ---------------------------------------------------------------- stairs

STAIR_HEIGHT = 48     # 32 px of ground plus one 16 px level
STEPS = 4
TREAD = 7          # rows of each north step that are tread; the rest is riser


def stairs_north():
    """Going up toward the top of the screen: four steps, each a lit tread over a shaded
    riser, with low stone cheeks on both sides. Fills the whole 32x48."""
    canvas = Canvas(TILE, STAIR_HEIGHT, STONE["base"])
    step = STAIR_HEIGHT // STEPS
    for i in range(STEPS):
        top = i * step
        canvas.rect(0, top, TILE, TREAD, STONE["base"])                 # tread
        canvas.rect(0, top, TILE, 1, STONE["accent"])                   # lit front edge
        canvas.rect(0, top + TREAD, TILE, step - TREAD, STONE["shadow"])  # riser
        canvas.rect(0, top + step - 1, TILE, 1, STONE["detail"])        # foot of the riser
        for x in (9, 22):                                               # joints between slabs
            canvas.rect(x + (i % 2) * 3, top + TREAD, 1, step - TREAD - 1, STONE["detail"])
    _stair_cheeks(canvas, 0, STAIR_HEIGHT)
    return canvas


def stairs_south():
    """Going up toward the camera: from above only the treads show, the top 16 rows."""
    canvas = Canvas(TILE, STAIR_HEIGHT)
    height = TILE - 16
    tread = height // STEPS
    for i in range(STEPS):
        top = i * tread
        canvas.rect(0, top, TILE, tread, STONE["base"])
        canvas.rect(0, top + tread - 1, TILE, 1, STONE["accent"] if i < STEPS - 1 else STONE["base"])
        canvas.rect(0, top, TILE, 1, STONE["shadow"])
    _stair_cheeks(canvas, 0, height)
    return canvas


def stairs_east():
    """Going up toward the right: a sloped strip of treads (a parallelogram, 16 px higher on
    the right) and below it the triangle of stone wall under the high side. The texture is
    laid out the way it's drawn: left edge from y 16 to 48, right edge from 0 to 32."""
    canvas = Canvas(TILE, STAIR_HEIGHT)
    width = TILE // STEPS
    for x in range(TILE):
        rise = 16 * (x + 0.5) / TILE
        top, bottom = int(16 - rise + 0.5), int(48 - rise + 0.5)
        step = x // width
        for y in range(top, bottom):
            color = STONE["base"]
            if x % width == width - 1:
                color = STONE["detail"]          # riser edge between treads
            elif x % width == 0:
                color = STONE["accent"]          # lit lip of each tread
            canvas.put(x, y, color)
        # Wall under the slope: from the slope's bottom edge down to row 48.
        for y in range(bottom, STAIR_HEIGHT):
            color = STONE["shadow"]
            if (y - bottom) % 6 == 5 or (x + step * 3) % 11 == 0:
                color = STONE["detail"]
            canvas.put(x, y, color)
        canvas.put(x, bottom - 1, STONE["shadow"])
    for y in range(STAIR_HEIGHT):
        for x in range(TILE):
            if canvas.get(x, y)[3] and not canvas.get(x, y - 1)[3]:
                canvas.put(x, y, STONE["accent"])
    return canvas


def _stair_cheeks(canvas, top, bottom):
    for y in range(top, bottom):
        canvas.put(0, y, OUTLINE)
        canvas.put(1, y, STONE["accent"])
        canvas.put(2, y, STONE["shadow"])
        canvas.put(TILE - 3, y, STONE["accent"])
        canvas.put(TILE - 2, y, STONE["shadow"])
        canvas.put(TILE - 1, y, OUTLINE)


def build_stairs():
    """tile_stairs.png: north, south, east and west stairs side by side, 32x48 each."""
    east = stairs_east()
    west = Canvas(TILE, STAIR_HEIGHT)
    west.image = east.image.transpose(Image.FLIP_LEFT_RIGHT)
    sheet = Canvas(TILE * 4, STAIR_HEIGHT)
    for index, canvas in enumerate((stairs_north(), stairs_south(), east, west)):
        sheet.image.paste(canvas.image, (index * TILE, 0))
    return sheet


# ---------------------------------------------------------------- cliff faces

SEGMENT = 16

# ---- Cliff look (redrawn 2026-12-12 from the owner's reference images, style only) ----
# A raised top is wrapped in a band of sand. Where the top drops to the left or right,
# the navy outline sits outside the band with a sliver of the cliff's side wall between
# them, and that sliver widens into the front face below, so the face turns the corner
# into the side wall. On the back and front the navy outline runs straight outside the
# sand (these are all edges you can't jump down; owner, 2026-12-12), so round every corner
# one outline carries on unbroken into the next edge's. The face is warm
# red earth with long dark streaks running down it and no seams between levels; the
# outline runs round its ends and along its foot, rounded at the bottom corners.

# Sand band width (pixels in from the outer edge, past the outline and side wall) and how
# its inner edge, against the grass, steps in and out along it: per pixel, repeating
# every tile (ends 0 so tiles join).
SAND_BAND = 4
SAND_EDGE = [0, 0, 1, 1, 0, 0, -1, 0, 0, 1, 0, 0, 0, -1, -1, 0,
             0, 0, 1, 0, 0, -1, 0, 0, 1, 1, 1, 0, 0, -1, 0, 0]
# The outline wobbles out by a pixel here and there (per pixel along, repeating), so a
# long side reads as earth and not a ruled line.
OUTLINE_WOBBLE = [0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0,
                  0, 0, 0, 0, 0, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0]
# The side wall sliver between the outline and the sand on a left or right drop.
WALL_SLIVER = 2
# Dark green tufts along the grass side of the sand edge, and sand specks just inside the
# grass: x positions along the edge (repeating every tile).
EDGE_TUFTS = (3, 4, 11, 19, 20, 27)
EDGE_SPECKS = (8, 23)
# The face's dark streaks: (x, first row, length, width), the same in every segment and
# wrapping round its 16 rows so stacked levels run on into each other. The bottom end of
# each streak narrows to one pixel.
FACE_STREAKS = [(1, 2, 9, 2), (6, 10, 8, 1), (9, 0, 6, 2), (14, 6, 10, 2), (19, 13, 7, 1),
                (21, 1, 8, 2), (26, 8, 9, 2), (30, 14, 6, 1)]
# A few lit flecks on the face (accent): (x, row).
FACE_FLECKS = [(4, 5), (12, 12), (17, 3), (24, 14), (29, 6)]
# Grass tufts that poke up over the outline at the face's foot: x positions.
CLIFF_FOOT_TUFTS = (2, 9, 16, 23, 28)
# Rows at the bottom of a face's foot that the outline of an open end stops above (kept
# for GymBlockBuilder, which squeezes a curved face above them).
CLIFF_FOOT_ROWS = 3


def cliff_segment(seed, lip, foot, ends=()):
    """One level of a raised block's front face: warm red earth with long dark streaks
    (FACE_STREAKS) that run on from one segment into the next. lip is the top segment's
    edge: "grass" (a ledge you can jump down from: grass hangs over it, outlined), "earth"
    (any other cliff: under the top's outlined front rim, a lit top edge) or None (not the top segment). The
    bottom segment (foot) ends on the navy outline with grass tufts poking up over it.
    ends: the open ends ("left", "right"), see _add_face_end()."""
    canvas = Canvas(TILE, SEGMENT, CLIFF["base"])
    for sx, first, length, width in FACE_STREAKS:
        for step in range(length):
            y = (first + step) % SEGMENT
            w = 1 if step >= length - 2 else width
            for dx in range(w):
                canvas.put((sx + dx) % TILE, y, CLIFF["shadow"])
    for fx, fy in FACE_FLECKS:
        canvas.put(fx, fy, CLIFF["accent"])
    if lip == "grass":
        for x in range(TILE):
            drop = 2 + (1 if FRINGE_WOBBLE[x] > 0 else 0) + (1 if x % 7 == 3 else 0)
            for y in range(drop):
                canvas.put(x, y, GRASS["base"])
            canvas.put(x, drop - 1, GRASS["shadow"])
            canvas.put(x, drop, CLIFF["detail"])
        canvas.rect(0, 0, TILE, 1, GRASS["accent"])
    elif lip == "earth":
        # Under the front rim's outline, the face's top edge catches the light.
        for x in range(TILE):
            canvas.put(x, 0, CLIFF["accent"])
    if foot:
        # The outline along the foot, the face darker just above it, and grass tufts
        # poking up over it.
        canvas.rect(0, SEGMENT - 1, TILE, 1, OUTLINE)
        for x in range(TILE):
            if canvas.get(x, SEGMENT - 2) == CLIFF["base"]:
                canvas.put(x, SEGMENT - 2, CLIFF["shadow"])
        for x in CLIFF_FOOT_TUFTS:
            canvas.put(x, SEGMENT - 1, GRASS["base"])
            canvas.put(x + 1, SEGMENT - 1, GRASS["detail"])
            canvas.put(x, SEGMENT - 2, GRASS["detail"])
    for side in ends:
        _add_face_end(canvas, side, lip, foot)
    return canvas


def _add_face_end(canvas, side, lip, foot):
    """The open end of a face: the navy outline down its edge (wobbling with the side
    rim's outline above, so they join), the face beside it shaded on the right end and lit
    on the left, and at the foot the corner rounded off: the outline steps in two pixels
    over the bottom three rows, the ground showing outside it."""
    def column(across):
        return across if side == "left" else TILE - 1 - across

    rows = SEGMENT - 3 if foot else SEGMENT
    for y in range(rows):
        out = OUTLINE_WOBBLE[(y + 16) % TILE] if lip is None else 0
        for across in range(out):
            canvas.put(column(across), y, CLEAR)
        canvas.put(column(out), y, OUTLINE)
        tone = CLIFF["accent"] if side == "left" else CLIFF["shadow"]
        if lip == "earth" and y < 3 and canvas.get(column(out + 1), y) == SAND["base"]:
            continue
        canvas.put(column(out + 1), y, tone)
    if foot:
        # Rounded bottom corner: 1, 2 then 3 pixels cut away, ground (clear) outside.
        for y, cut in ((SEGMENT - 3, 0), (SEGMENT - 2, 1), (SEGMENT - 1, 2)):
            for across in range(cut):
                canvas.put(column(across), y, CLEAR)
            canvas.put(column(cut), y, OUTLINE)
            if cut < 2:
                canvas.put(column(cut + 1), y, OUTLINE if y == SEGMENT - 1 else CLIFF["shadow"])


RIM = SAND_BAND + WALL_SLIVER + 3   # widest the rim gets, in pixels
# Radius of the rounded corners where two rims meet, in pixels (owner's feedback,
# 2026-12-11: rounded corners instead of two harsh lines meeting).
RIM_CORNER_RADIUS = 9
# Combined rim frames: one per set of sides that drop away (bit 1 back, 2 left, 4 right,
# 8 front). The front rim is for a cliff face you can't jump down; a ledge's front has
# the grass lip on its face instead.
RIM_BACK, RIM_LEFT, RIM_RIGHT, RIM_FRONT = 1, 2, 4, 8
RIM_COMBOS = 16
# Radius of the wider curve at an inner front corner (see front_fillet()), in pixels.
FILLET_RADIUS = 12


def _rim_color(across, along, side, plain_lip, wall=None):
    """The colour of a rim pixel across pixels in from the outer edge (a float, rounded
    down), along it at along, or None past the rim (the top's grass shows). side picks the
    layers: every rim starts with the navy outline (wobbling out by a pixel now and then),
    as these are all edges you can't jump down (owner, 2026-12-12: keep the outline on
    them, so round a corner it runs on into the next edge's). "left" and "right" drops
    then have the side wall sliver (lit on the left wall, shaded on the right); then the
    sand. wall overrides how many pixels of sliver there are (round a corner it narrows
    to nothing, while the outline carries on).
    The sand's inner edge steps in and out against the grass, with dark green tufts and
    a sand speck or two on the grass side; plain_lip keeps it even (near corners)."""
    if wall is None:
        wall = WALL_SLIVER if side in ("left", "right") else 0
    a = along % TILE
    step = int(across)
    if step < 0:
        return None
    # Only the side outlines wobble: along the back and front it runs straight, so it
    # reads as one clean line and never lets the grass under the overlay show through.
    outline_at = 0 if plain_lip or side in ("back", "front") else OUTLINE_WOBBLE[a]
    if step < outline_at:
        return CLEAR_GROUND
    if step == outline_at:
        return OUTLINE
    if step <= wall + outline_at:
        return CLIFF["accent"] if side == "left" else CLIFF["shadow"]
    step -= 1 + wall + outline_at
    depth = SAND_BAND + (0 if plain_lip else SAND_EDGE[a])
    if step < depth:
        return SAND["base"]
    if plain_lip:
        return None
    if step == depth and a in EDGE_TUFTS:
        return GRASS["detail"]
    if step == depth + 1 and a in EDGE_SPECKS:
        return SAND["base"]
    return None


# Where the outline wobbles out, the pixel outside it is the lower ground: clear, and
# GymBlockBuilder cuts the top's grass away there so the floor below shows.
CLEAR_GROUND = None


def cliff_rim(sides):
    """A 32x32 overlay for a raised block's grass top: the rim along every side that drops
    away (_rim_color()), drawn together so where two meet at a back corner the band curves
    round (radius RIM_CORNER_RADIUS) and the side wall of the side narrows to
    nothing round the curve (the back has none) while the outline runs on round it; outside the curve it
    is clear, and GymBlockBuilder cuts the top's grass away there too, so the floor below
    (a path running behind the block) shows through (owner, 2026-12-12). At a front corner the side's outline and wall run straight
    down into the face's open end, and the front outline runs on to meet them. sides is a RIM_* bit mask."""
    canvas = Canvas(TILE, TILE)
    r = RIM_CORNER_RADIUS
    corners = []
    if sides & RIM_BACK and sides & RIM_LEFT:
        corners.append((r, r))
    if sides & RIM_BACK and sides & RIM_RIGHT:
        corners.append((TILE - r, r))
    for y in range(TILE):
        for x in range(TILE):
            px, py = x + 0.5, y + 0.5
            color = None
            corner = next((c for c in corners
                           if (px < c[0]) == (c[0] < TILE / 2) and abs(px - c[0]) < r
                           and (py < c[1]) == (c[1] < TILE / 2) and abs(py - c[1]) < r), None)
            if corner is not None:
                cx, cy = corner
                distance = math.hypot(px - cx, py - cy)
                across = r - distance
                if across < 0:
                    color = None   # outside the curve: the ground below shows (GymBlockBuilder cuts the top's grass away)
                else:
                    toward_side = abs(px - cx) / max(distance, 0.001)
                    side = "left" if cx < TILE / 2 else "right"
                    wall = round(WALL_SLIVER * min(1.0, toward_side * 1.4) ** 2)
                    color = _rim_color(across, x + y, side, True, wall)
            else:
                edges = []
                if sides & RIM_BACK:
                    edges.append((y, x, "back"))
                if sides & RIM_LEFT:
                    edges.append((x, y, "left"))
                if sides & RIM_RIGHT:
                    edges.append((TILE - 1 - x, y, "right"))
                if sides & RIM_FRONT:
                    edges.append((TILE - 1 - y, x, "front"))
                if edges:
                    across, along, side = min(edges)
                    if side == "front":
                        across, along, side = min((e for e in edges if e[2] != "front" and e[0] < RIM),
                                                  default=(across, along, side))
                        if side != "front" and TILE - 1 - y == 0 and across >= 1:
                            across, along, side = 0, x, "front"   # its outline runs on to the corner
                    near_corner = any(other != side and d < RIM + 1 for d, _, other in edges)
                    color = _rim_color(across, along, side, near_corner)
                    if color is None and side != "front" and sides & RIM_FRONT and TILE - 1 - y < SAND_BAND:
                        color = SAND["base"]   # the front band under a side rim's grass edge
            if color is not None:
                canvas.put(x, y, color)
    return canvas



def corner_notch(side):
    """The inner back corner ("left" or "right") of a raised top, where the two sides next
    to it stay level but the diagonal drops away: the side rim of the top behind and the
    back rim of the top beside meet here, so it draws a quarter ring round the corner that
    joins them in a curve, the side's wall tapering away round it while the outline runs on."""
    canvas = Canvas(TILE, TILE)
    cx = 0 if side == "left" else TILE
    for y in range(RIM + 1):
        for x in range(TILE):
            px, py = x + 0.5, y + 0.5
            if abs(px - cx) > RIM + 1:
                continue
            across = math.hypot(px - cx, py)
            # Just under the side rim of the top behind (u > py) the band is still the
            # side's, outline and wall and all; turning down toward the end of the back
            # rim beside it, the wall narrows to nothing (the back has none); the outline runs on.
            u = abs(px - cx)
            sideness = u / max(across, 0.001)
            wall = round(WALL_SLIVER * max(0.0, sideness * 1.6 - 0.6) ** 2)
            color = _rim_color(across, x + y, side, True, wall)
            if color is not None:
                canvas.put(x, y, color)
    return canvas


def _distance_to_rect(px, py, x0, y0):
    """Distance from a point to the quarter plane x >= x0, y >= y0."""
    return math.hypot(max(0.0, x0 - px), max(0.0, y0 - py))


def _arc_pixels(cx, cy, r, x0, y0):
    """The pixels of a one-pixel line along the quarter circle of radius r round (cx, cy)
    that bulges up and to the left, inside the box from (x0, y0) to the centre: where the
    arc runs more up and down, the pixel nearest it in each row; where it runs more across,
    the nearest in each column. So it steps cleanly, with no doubled pixels."""
    pixels = set()
    for y in range(y0, cy):
        dy = cy - (y + 0.5)
        if dy <= r / math.sqrt(2):
            pixels.add((int(cx - math.sqrt(r * r - dy * dy)), y))
    for x in range(x0, cx):
        dx = cx - (x + 0.5)
        if dx <= r / math.sqrt(2):
            pixels.add((x, int(cy - math.sqrt(r * r - dx * dx))))
    return pixels


def front_fillet(side):
    """A 32x32 overlay centred on an inner front corner: where a raised top's front edge
    (a cliff face below it) meets the side rim of the top in front of it on one side
    ("left": that top is to the left and in front). Without it the two outlines meet at a
    sharp corner; this curves the rim round the corner with radius FILLET_RADIUS, filling the
    inside of the curve, over the top of the face, with grass (owner, 2026-12-11: a little
    grass round the corner of the bottom of a higher level is fine). Drawn for the left
    corner and mirrored for the right."""
    canvas = Canvas(TILE, TILE)
    c, r = TILE // 2, FILLET_RADIUS
    # The outline sits just outside the low ground, as on the straight rims: half a pixel
    # out from the curve.
    arc = _arc_pixels(c + r, c + r, r + 0.5, c - 1, c - 1)
    # The side wall sliver follows the outline in clean one-pixel arcs too.
    wall_arcs = [_arc_pixels(c + r, c + r, r + 0.5 + k, c - 1, c - 1) for k in range(1, WALL_SLIVER + 1)]
    for y in range(TILE):
        for x in range(TILE):
            px, py = x + 0.5, y + 0.5
            if px < c and py < c:
                continue   # the block beside, behind the corner: not ours
            # The low ground (and the face) is the quarter plane right of and below the
            # corner, less the rounded bit: distance to it gives the rim's bands.
            in_curve = px >= c and py >= c and px < c + r and py < c + r
            centre_distance = math.hypot(px - (c + r), py - (c + r))
            if in_curve:
                if (x, y) in arc:
                    canvas.put(x, y, OUTLINE)   # one clean line, no doubled pixels
                    continue
                if centre_distance < r + 0.5:
                    continue   # inside the curve: the face shows
                across = max(1.0, centre_distance - r + 0.5)
            else:
                across = min(_distance_to_rect(px, py, c + r, c), _distance_to_rect(px, py, c, c + r),
                             max(0.0, centre_distance - r))
            if across <= 0.0 and not in_curve:
                continue   # the face or the ground below: leave it
            # The top beside shows its rim on the side facing the corner: mirrored below for
            # the right corner, so pick the colours that come out right after the flip.
            band = "front" if py < c + (px - c) else ("right" if side == "left" else "left")
            wall = None
            if in_curve:
                # Round the curve the side's wall narrows to nothing as it turns
                # to face front, while the outline runs on round it.
                turn = math.atan2(c + r - px, c + r - py) / (math.pi / 2)
                band = "right" if side == "left" else "left"
                wall = round(WALL_SLIVER * turn)
            color = _rim_color(across, x + y, band, True, wall)
            if in_curve and color in (CLIFF["accent"], CLIFF["shadow"]):
                color = SAND["base"]   # the sliver goes only where its own arcs run
            if in_curve:
                for k, wall_arc in enumerate(wall_arcs, 1):
                    if (x, y) in wall_arc and wall >= k:
                        color = _rim_color(1.0, 0, band, True, WALL_SLIVER)
            if color is None:
                # Inside the curve, and where the straight rims of the two tops ran before
                # the curve took over, plain grass; elsewhere the tops' own grass shows.
                covers_rim = (px < c and px >= c - RIM - 1) or (py < c and py >= c - RIM - 1)
                if not in_curve and not covers_rim:
                    continue
                color = GRASS["base"]
            canvas.put(x, y, color)
    if side == "right":
        canvas.image = canvas.image.transpose(Image.FLIP_LEFT_RIGHT)
    return canvas


def grass_lip(side):
    """A ledge's edge on its drop side (back, left or right; a ledge dropping south shows
    it on its face): grass hanging over the edge you can jump down from, with the navy
    outline outside it, instead of the earth rim."""
    canvas = Canvas(TILE, TILE)
    for along in range(TILE):
        depth = 3 + (1 if FRINGE_WOBBLE[along] > 0 else 0)
        for across in range(depth + 1):
            if across == 0:
                color = OUTLINE
            elif across == 1:
                color = GRASS["accent"]
            elif across == depth:
                color = GRASS["shadow"]
            else:
                color = GRASS["base"]
            if side == "back":
                canvas.put(along, across, color)
            elif side == "left":
                canvas.put(across, along, color)
            else:
                canvas.put(TILE - 1 - across, along, color)
    return canvas


# Face segment frames (columns): (lip, foot). 0-3 as before with the grass lip (ledges),
# 4 and 5 the top and one-level segments with the plain earth lip.
FACE_FRAMES = (("grass", False), (None, False), ("grass", True), (None, True), ("earth", False), ("earth", True))
# Face end variants (rows): which ends are open.
FACE_ENDS = ((), ("left",), ("right",), ("left", "right"))


def build_cliff():
    """tile_cliff.png. Top four rows, 32x16 segments: columns are the frame (FACE_FRAMES), rows
    the open ends (0 none, 1 left, 2 right, 3 both). Below, 32x32: the eight combined rims
    (RIM_* bit mask as the frame, 0 empty), the two inner corner notches (left, right),
    a ledge's grass lip for the back, left and right, then the inner front corner curves
    (left, right), each centred on its corner."""
    rim_frames = [cliff_rim(sides) for sides in range(RIM_COMBOS)]
    rim_frames += [corner_notch("left"), corner_notch("right")]
    rim_frames += [grass_lip(side) for side in ("back", "left", "right")]
    rim_frames += [front_fillet("left"), front_fillet("right")]
    faces_height = SEGMENT * len(FACE_ENDS)
    sheet = Canvas(TILE * max(len(rim_frames), len(FACE_FRAMES)), faces_height + TILE)
    for row, ends in enumerate(FACE_ENDS):
        for frame, (lip, foot) in enumerate(FACE_FRAMES):
            segment = cliff_segment(1 + frame % 2, lip, foot, ends)
            sheet.image.paste(segment.image, (frame * TILE, row * SEGMENT))
    for frame, canvas in enumerate(rim_frames):
        sheet.image.paste(canvas.image, (frame * TILE, faces_height))
    return sheet


# ---------------------------------------------------------------- houses

# Half-timbered houses: cream plaster between dark timber, on a stone footing, under a
# red shingle roof. Light from the left, navy outline on open edges, like the cliffs.
PLASTER = tones("#e6d9bc", "#cdbd98", "#f4ecd6", "#a8966f")
TIMBER = tones("#6b4630", "#523422", "#87593b", "#382114")
ROOF = tones("#a8513b", "#87402f", "#c66e50", "#5e2a20")
PLANK = tones("#b08657", "#97714a", "#c89e6c", "#6e5034")
GLASS = tones("#5d7fa6", "#46658a", "#b4d0e6", "#2f4766")
IRON = hex_color("#4a4a58")

# Wall face frames (columns of prop_house.png's top rows), one 32x16 segment per level like
# tile_cliff.png: rows are the open ends (FACE_ENDS).
HOUSE_FACE_FRAMES = ("top", "window", "middle", "bottom", "single")
POST = 3            # width of the timber post at the left of every wall segment
BEAM = 3            # rows of the timber beam along the top of a wall
FOOTING = 7         # rows of stone footing at the bottom of a wall
ROOF_ROW = 6        # rows per row of shingles
ROOF_TILE = (64, 24)   # a patch of shingles that tiles every way: four rows
SHINGLE = 8         # width of one shingle
HOUSE_TILES_Y = SEGMENT * 4        # wall top and floors, 32x32
ROOF_Y = HOUSE_TILES_Y + TILE      # roof strips, 32 wide
DOOR_Y = ROOF_Y + ROOF_TILE[1]     # the door panel
DOOR_SIZE = (28, 26)


def _plaster(canvas, top, bottom, seed):
    """Plaster from row top to bottom: a few shaded and lit flecks, never on the post."""
    rng = random.Random(seed)
    canvas.rect(0, top, TILE, bottom - top, PLASTER["base"])
    for _ in range((bottom - top) // 2):
        x, y = rng.randint(POST + 1, TILE - 2), rng.randint(top, bottom - 1)
        canvas.put(x, y, PLASTER["shadow"] if rng.random() < 0.6 else PLASTER["accent"])


def _timber_post(canvas, top, bottom):
    for y in range(top, bottom):
        canvas.put(0, y, TIMBER["accent"])
        canvas.put(1, y, TIMBER["base"])
        canvas.put(2, y, TIMBER["shadow"])
        canvas.put(POST, y, PLASTER["shadow"])        # the post's shadow on the plaster


def _timber_beam(canvas, y):
    canvas.rect(0, y, TILE, 1, TIMBER["accent"])
    canvas.rect(0, y + 1, TILE, BEAM - 2, TIMBER["base"])
    canvas.rect(0, y + BEAM - 1, TILE, 1, TIMBER["detail"])
    for x in (9, 23):                                  # grain
        canvas.put(x, y + 1, TIMBER["shadow"])


def _stone_footing(canvas, top):
    """Rough stone blocks from row top to the bottom, mortar lines between, the lowest row
    dark where the wall meets the ground."""
    canvas.rect(0, top, TILE, SEGMENT - top, STONE["base"])
    canvas.rect(0, top, TILE, 1, STONE["accent"])
    middle = top + (SEGMENT - top) // 2
    canvas.rect(0, middle, TILE, 1, STONE["shadow"])
    for x in range(2, TILE, 8):
        canvas.rect(x, top + 1, 1, middle - top - 1, STONE["shadow"])
        canvas.rect((x + 4) % TILE, middle + 1, 1, SEGMENT - middle - 2, STONE["shadow"])
        canvas.put(x + 1, top + 1, STONE["accent"])
    canvas.rect(0, SEGMENT - 1, TILE, 1, STONE["detail"])


def _window(canvas):
    """A small four-pane window with a timber frame and a stone sill, in rows 4 to 14."""
    x0, y0, w, h = 10, 4, 12, 10
    canvas.rect(x0, y0, w, h, TIMBER["base"])
    canvas.rect(x0, y0, w, 1, TIMBER["detail"])
    canvas.rect(x0 + 1, y0 + 1, w - 2, h - 2, GLASS["base"])
    canvas.rect(x0 + 1, y0 + 1, w - 2, 1, GLASS["detail"])          # shade under the lintel
    canvas.rect(x0 + w // 2, y0 + 1, 1, h - 2, TIMBER["shadow"])     # mullion
    canvas.rect(x0 + 1, y0 + h // 2, w - 2, 1, TIMBER["shadow"])     # transom
    canvas.stamp(x0 + 2, y0 + 2, ["ab", "a."], {"a": GLASS["accent"], "b": GLASS["shadow"]})
    canvas.stamp(x0 + w // 2 + 1, y0 + h // 2 + 1, ["a"], {"a": GLASS["accent"]})
    canvas.rect(x0 - 1, y0 + h, w + 2, 1, STONE["accent"])          # sill
    canvas.rect(x0 - 1, y0 + h + 1, w + 2, 1, PLASTER["detail"])


def house_wall(kind, ends=()):
    """One level of a house wall's face. kind: "top" (a beam along the top), "window" (the
    top with a window), "middle" (plain plaster), "bottom" (a stone footing) or "single"
    (a one-level wall: beam and footing). Every segment has a timber post at its left, so
    a long wall reads as framed bays. ends: the open ends, with a corner post and the navy
    outline."""
    canvas = Canvas(TILE, SEGMENT)
    top = BEAM if kind in ("top", "window", "single") else 0
    bottom = SEGMENT - FOOTING if kind in ("bottom", "single") else SEGMENT
    _plaster(canvas, top, bottom, len(kind))
    _timber_post(canvas, top, bottom)
    if top:
        _timber_beam(canvas, 0)
    if bottom < SEGMENT:
        canvas.rect(0, bottom - 1, TILE, 1, PLASTER["detail"])       # sill shadow on the plaster
        _stone_footing(canvas, bottom)
    if kind == "window":
        _window(canvas)
    for side in ends:
        x = 0 if side == "left" else TILE - 1
        step = 1 if side == "left" else -1
        for y in range(SEGMENT):
            canvas.put(x, y, OUTLINE)
            if y < bottom:
                canvas.put(x + step, y, TIMBER["accent"] if side == "left" else TIMBER["shadow"])
                canvas.put(x + 2 * step, y, TIMBER["base"])
    return canvas


def wall_top(seed):
    """The top of a house wall, seen with the roof off: the timber top plate, boards
    running east-west with staggered joints."""
    rng = random.Random(seed)
    canvas = Canvas(TILE, TILE, TIMBER["base"])
    for row in range(4):
        y = row * 8
        canvas.rect(0, y, TILE, 1, TIMBER["accent"])
        canvas.rect(0, y + 7, TILE, 1, TIMBER["detail"])
        joint = (row * 13 + 5) % TILE
        canvas.rect(joint, y + 1, 1, 6, TIMBER["detail"])
        for _ in range(3):
            gx, gy = rng.randint(0, TILE - 5), y + rng.randint(2, 5)
            canvas.rect(gx, gy, 4, 1, TIMBER["shadow"])
    return canvas


def floor_planks(seed):
    """Indoor floor: warm boards running east-west, staggered joints, a nail at each end."""
    rng = random.Random(seed)
    canvas = Canvas(TILE, TILE, PLANK["base"])
    for row in range(4):
        y = row * 8
        canvas.rect(0, y, TILE, 1, PLANK["accent"])
        canvas.rect(0, y + 7, TILE, 1, PLANK["detail"])
        joint = (row * 11 + seed * 7) % TILE
        canvas.rect(joint, y + 1, 1, 6, PLANK["detail"])
        canvas.put((joint + 2) % TILE, y + 2, PLANK["shadow"])
        canvas.put((joint - 2) % TILE, y + 5, PLANK["shadow"])
        for _ in range(2):
            gx, gy = rng.randint(0, TILE - 6), y + rng.randint(2, 5)
            canvas.rect(gx, gy, rng.randint(3, 5), 1, PLANK["shadow"])
    return canvas


def roof_shingles(colors, seed):
    """Four rows of shingles (ROOF_TILE), tiling every way: each shingle lit on its left,
    a dark line under each row, every other row shifted half a shingle. Some shingles are
    weathered darker or newer and lighter, so a big roof doesn't read as wallpaper."""
    rng = random.Random(seed)
    width, height = ROOF_TILE
    canvas = Canvas(width, height, colors["base"])
    for row in range(height // ROOF_ROW):
        y = row * ROOF_ROW
        shift = (SHINGLE // 2) * (row % 2)
        for x in range(shift, width + shift, SHINGLE):
            roll = rng.random()
            face = colors["shadow"] if roll < 0.18 else colors["accent"] if roll > 0.92 else colors["base"]
            for dx in range(SHINGLE):
                canvas.rect((x + dx) % width, y, 1, ROOF_ROW - 2, face)
            canvas.rect(x % width, y, 1, ROOF_ROW - 1, colors["detail"])
            canvas.rect((x + 1) % width, y, 1, ROOF_ROW - 2, colors["accent"])
        canvas.rect(0, y + ROOF_ROW - 2, width, 1, colors["shadow"])
        canvas.rect(0, y + ROOF_ROW - 1, width, 1, colors["detail"])
    return canvas


def roof_ridge():
    """The ridge cap, 32x6: a rounded roll of shingle, lit on top."""
    canvas = Canvas(TILE, ROOF_ROW)
    for y, color in enumerate((OUTLINE, ROOF["accent"], ROOF["base"], ROOF["shadow"], ROOF["detail"], OUTLINE)):
        canvas.rect(0, y, TILE, 1, color)
    for x in range(0, TILE, SHINGLE):
        canvas.rect(x, 1, 1, 4, ROOF["detail"])
    return canvas


def roof_eave():
    """The eave, 32x6: the fascia board along the roof's front edge, then the roof's
    see-through shadow on the wall below it."""
    canvas = Canvas(TILE, ROOF_ROW)
    canvas.rect(0, 0, TILE, 1, ROOF["detail"])
    canvas.rect(0, 1, TILE, 1, TIMBER["accent"])
    canvas.rect(0, 2, TILE, 1, TIMBER["base"])
    canvas.rect(0, 3, TILE, 1, OUTLINE)
    canvas.rect(0, 4, TILE, 2, SHADOW)
    return canvas


def door_panel():
    """The door, without its outline (drawn round it in Godot as it swings): four vertical
    boards, two iron straps and a brass ring."""
    w, h = DOOR_SIZE
    canvas = Canvas(w, h, PLANK["shadow"])
    board = w // 4
    for i in range(4):
        x = i * board
        canvas.rect(x, 0, 1, h, PLANK["accent"])
        canvas.rect(x + 1, 0, board - 2, h, PLANK["shadow"] if i % 2 else PLANK["base"])
        canvas.rect(x + board - 1, 0, 1, h, PLANK["detail"])
    for y in (5, h - 7):
        canvas.rect(0, y, w, 2, IRON)
        canvas.rect(0, y, w, 1, STONE["shadow"])
        for x in range(2, w, board):
            canvas.put(x, y + 1, STONE["accent"])
    canvas.stamp(w - 7, h // 2 - 1, [".a.", "a.b", ".b."], {"a": FLOWER_CENTRE, "b": DIRT["detail"]})
    return canvas


def build_house():
    """prop_house.png: wall segments (HOUSE_FACE_FRAMES as columns, FACE_ENDS as rows, 32x16),
    then the wall top and two floor tiles (32x32), then the roof: front and back shingles
    (ROOF_TILE), the ridge and under it the eave (32x6); then the door panel."""
    sheet = Canvas(TILE * len(HOUSE_FACE_FRAMES), DOOR_Y + DOOR_SIZE[1])
    for row, ends in enumerate(FACE_ENDS):
        for frame, kind in enumerate(HOUSE_FACE_FRAMES):
            sheet.image.paste(house_wall(kind, ends).image, (frame * TILE, row * SEGMENT))
    for index, canvas in enumerate((wall_top(3), floor_planks(1), floor_planks(2))):
        sheet.image.paste(canvas.image, (index * TILE, HOUSE_TILES_Y))
    back = tones("#87402f", "#6e3427", "#a8513b", "#4e231b")      # the back slope, in shade
    sheet.image.paste(roof_shingles(ROOF, 1).image, (0, ROOF_Y))
    sheet.image.paste(roof_shingles(back, 2).image, (ROOF_TILE[0], ROOF_Y))
    sheet.image.paste(roof_ridge().image, (ROOF_TILE[0] * 2, ROOF_Y))
    sheet.image.paste(roof_eave().image, (ROOF_TILE[0] * 2, ROOF_Y + ROOF_ROW))
    sheet.image.paste(door_panel().image, (0, DOOR_Y))
    return sheet


# ---------------------------------------------------------------- fences

FENCE_POST = (7, 20)       # a post with its outline; its foot on the bottom row
FENCE_RAIL_ROWS = (5, 11)  # heights of the two rails above the ground (GymFence.RAIL_HEIGHTS)
GATE_PANEL = (26, 14)


def fence_post():
    """A squared post with a pointed cap, lit on the left, outlined."""
    w, h = FENCE_POST
    canvas = Canvas(w, h)
    for y in range(2, h - 1):
        canvas.put(1, y, BARK["accent"])
        canvas.rect(2, y, 2, 1, BARK["base"])
        canvas.put(4, y, BARK["shadow"])
    canvas.stamp(1, 0, ["..a..", ".aab.", "aabbb"], {"a": BARK["accent"], "b": BARK["shadow"]})
    canvas.rect(1, h - 2, 4, 1, BARK["detail"])                 # damp foot
    canvas.put(2, 8, BARK["detail"])                              # knot
    add_outline(canvas)
    return canvas


def fence_rails(length, vertical=False):
    """The two rails from a post toward its neighbour. Across (east-west): two lit boards
    seen side on, 9 rows from the top rail down to the lower one. Along (north-south): the
    boards seen end on from above, a narrow strip."""
    if vertical:
        canvas = Canvas(4, length)
        for y in range(length):
            canvas.put(0, y, OUTLINE)
            canvas.put(1, y, BARK["accent"] if y % 9 else BARK["base"])
            canvas.put(2, y, BARK["shadow"])
            canvas.put(3, y, OUTLINE)
        return canvas
    gap = FENCE_RAIL_ROWS[1] - FENCE_RAIL_ROWS[0]
    canvas = Canvas(length, gap + 4)
    for top in (0, gap):
        canvas.rect(0, top, length, 1, OUTLINE)
        canvas.rect(0, top + 1, length, 1, BARK["accent"])
        canvas.rect(0, top + 2, length, 1, BARK["shadow"])
        canvas.rect(0, top + 3, length, 1, OUTLINE)
        canvas.put((top * 3 + 5) % length, top + 1, BARK["base"])
    return canvas


def gate_panel():
    """The gate's panel without its outline: upright slats between two rails."""
    w, h = GATE_PANEL
    canvas = Canvas(w, h)
    for i in range(5):
        x = 1 + i * 5
        for y in range(h):
            canvas.put(x, y, BARK["accent"])
            canvas.put(x + 1, y, BARK["base"])
            canvas.put(x + 2, y, BARK["shadow"])
        canvas.put(x + 1, 0, BARK["accent"])
    for y in (2, h - 4):
        canvas.rect(0, y, w, 1, BARK["accent"])
        canvas.rect(0, y + 1, w, 1, BARK["shadow"])
        canvas.rect(0, y + 2, w, 1, BARK["detail"])
    return canvas


def build_fence():
    """prop_fence.png: the post (7x20) at (0,0), the east-west rails (16x10) at (8,0), the
    north-south rail (4x16) at (24,0), the gate panel (26x14) at (0,20)."""
    sheet = Canvas(32, FENCE_POST[1] + GATE_PANEL[1])
    sheet.image.paste(fence_post().image, (0, 0))
    sheet.image.paste(fence_rails(TILE // 2).image, (8, 0))
    sheet.image.paste(fence_rails(TILE // 2, True).image, (24, 0))
    sheet.image.paste(gate_panel().image, (0, FENCE_POST[1]))
    return sheet


# ---------------------------------------------------------------- trees

TREE_W, TREE_H = 64, 80
TRUNK_BASE = 77          # the ground line: the trunk's lowest pixels are on row 76


def add_outline(canvas):
    """Navy outline around everything drawn, on the outside (4-neighbour)."""
    filled = {(x, y) for y in range(canvas.height) for x in range(canvas.width) if canvas.get(x, y)[3] == 255}
    for x, y in list(filled):
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + dx, y + dy) not in filled:
                canvas.put(x + dx, y + dy, OUTLINE)


def draw_trunk(canvas, centre, top, width, colors):
    """A trunk from row top down to the ground line, flaring into roots at the bottom,
    shaded on the right with bark lines."""
    for y in range(top, TRUNK_BASE):
        flare = max(0, y - (TRUNK_BASE - 4))
        left = centre - width // 2 - flare
        right = centre + (width + 1) // 2 + flare
        for x in range(left, right):
            color = colors["base"]
            if x >= right - 3:
                color = colors["shadow"]
            elif x == left:
                color = colors["accent"]
            if (x - left) in (3, 6) and (y + x) % 5 != 0 and y < TRUNK_BASE - 3:
                color = colors["detail"]
            canvas.put(x, y, color)


def draw_clump(canvas, cx, cy, r, colors, painted):
    """One round clump of leaves: a lit rim on the upper left, a shaded crescent on the
    lower right, a few leaf marks, and a dark line where its lower edge overlaps clumps
    drawn before it (so each clump reads on its own)."""
    def inside(dx, dy):
        return dx * dx + dy * dy <= r * r

    rng = random.Random(int(cx * 31 + cy * 17))
    new = set()
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            if not inside(dx, dy):
                continue
            color = colors["base"]
            if not inside(dx + 2.5, dy + 2.5):
                color = colors["shadow"]
            elif not inside(dx - 1.5, dy - 1.5) and dx + dy < -r * 0.6:
                color = colors["accent"]
            on_rim = not inside(dx + 1, dy) or not inside(dx, dy + 1)
            if on_rim and dx + dy > -r * 0.3 and ((x + 1, y) in painted or (x, y + 1) in painted):
                color = colors["detail"]
            canvas.put(x, y, color)
            new.add((x, y))
    # Leaf marks: small shaded V shapes on the lit part.
    for _ in range(int(r // 3)):
        mx = int(cx + rng.uniform(-r * 0.6, r * 0.3))
        my = int(cy + rng.uniform(-r * 0.5, r * 0.3))
        if all(canvas.get(mx + i, my)[:3] == colors["base"][:3] for i in range(3)):
            canvas.put(mx, my, colors["shadow"])
            canvas.put(mx + 2, my, colors["shadow"])
            canvas.put(mx + 1, my + 1, colors["shadow"])
    painted |= new


def leafy_tree():
    """A round leafy tree: a bumpy crown of overlapping clumps on a short thick trunk."""
    canvas = Canvas(TREE_W, TREE_H)
    draw_trunk(canvas, 32, 44, 10, BARK)
    # Branches reaching into the crown.
    canvas.stamp(24, 46, ["x....", ".x...", "..x.."], {"x": BARK["shadow"]})
    canvas.stamp(36, 45, ["....x", "...x.", "..x.."], {"x": BARK["shadow"]})
    painted = set()
    clumps = [(32, 16, 12), (19, 22, 11), (45, 22, 11), (26, 12, 9), (39, 13, 9),
              (13, 34, 10), (51, 34, 10), (32, 30, 14), (22, 40, 10), (42, 40, 10), (32, 44, 8)]
    for cx, cy, r in clumps:
        draw_clump(canvas, cx, cy, r, LEAVES, painted)
    # Shade where the crown hangs over the trunk.
    for x in range(26, 39):
        for y in range(50, 53):
            if canvas.get(x, y)[:3] in (BARK["base"][:3], BARK["accent"][:3]):
                canvas.put(x, y, BARK["shadow"])
    add_outline(canvas)
    return canvas


def pine_tree():
    """A pine: four stacked tiers of drooping branches, narrower toward the top."""
    canvas = Canvas(TREE_W, TREE_H)
    draw_trunk(canvas, 32, 56, 6, BARK)
    tiers = [(8, 14, 9), (16, 26, 13), (27, 40, 17), (39, 58, 20)]   # top, bottom, half width
    painted = set()
    for top, bottom, half in tiers:
        for y in range(top, bottom):
            t = (y - top) / max(1, bottom - top - 1)
            width = 2 + (half - 2) * t
            for x in range(int(32 - width), int(32 + width) + 1):
                rel = (x + 0.5 - 32) / max(width, 1)
                droop = bottom - 1 - (2 if abs(rel) > 0.55 else 0) - (1 if (x // 3) % 2 else 0)
                if y > droop:
                    continue
                color = PINE["base"] if rel < 0.35 else PINE["shadow"]
                if rel < -0.25 and y < top + (bottom - top) * 0.6 and (x + y) % 4 == 0:
                    color = PINE["accent"]
                if y >= droop - 1 and (x, y + 1) in painted:
                    color = PINE["detail"]
                canvas.put(x, y, color)
                painted.add((x, y))
    canvas.stamp(31, 4, [".x.", "xxy"], {"x": PINE["base"], "y": PINE["shadow"]})
    add_outline(canvas)
    return canvas


def tree_shadow():
    """A soft navy oval under a tree, the same see-through navy as character shadows."""
    width, height = 40, 12
    canvas = Canvas(width, height)
    for y in range(height):
        for x in range(width):
            dx = (x + 0.5 - width / 2) / (width / 2)
            dy = (y + 0.5 - height / 2) / (height / 2)
            if dx * dx + dy * dy <= 1.0:
                canvas.put(x, y, SHADOW)
    return canvas


def build_trees():
    """prop_trees.png: the leafy tree and the pine side by side, 64x80 each."""
    sheet = Canvas(TREE_W * 2, TREE_H)
    sheet.image.paste(leafy_tree().image, (0, 0))
    sheet.image.paste(pine_tree().image, (TREE_W, 0))
    return sheet


BRIDGE_DECK = (6, 26)     # rows of the deck: planks from the north rail to the south one
BRIDGE_RAIL = 3           # rows of each side rail (a beam seen from above)
BRIDGE_PLANK = 4          # width of one plank, seam included
BRIDGE_POST = 4           # width of the end posts on the rails


def bridge_piece(west_post, east_post, seed):
    """One 32x32 cell of an east-west bridge seen from above: planks running north-south
    between two side rails, a post on each rail at a closed end, and the shadow it casts on
    the water below its south rail."""
    rng = random.Random(seed)
    canvas = Canvas(TILE, TILE)
    top, bottom = BRIDGE_DECK
    for x in range(TILE):
        seam = x % BRIDGE_PLANK == BRIDGE_PLANK - 1
        lit = x % BRIDGE_PLANK == 0
        for y in range(top, bottom):
            colour = PLANK["detail"] if seam else PLANK["accent"] if lit else PLANK["base"]
            canvas.put(x, y, colour)
        if not seam:
            canvas.put(x, bottom - 1, PLANK["shadow"])           # plank ends in shade
    for _ in range(5):                                            # nail heads and knots
        x = rng.randrange(TILE)
        if x % BRIDGE_PLANK == BRIDGE_PLANK - 1:
            continue
        canvas.put(x, rng.choice((top + 2, bottom - 3)), PLANK["detail"])
    for rail_top in (top - BRIDGE_RAIL, bottom):
        canvas.rect(0, rail_top - 1, TILE, 1, OUTLINE)
        canvas.rect(0, rail_top, TILE, 1, BARK["accent"])
        canvas.rect(0, rail_top + 1, TILE, BRIDGE_RAIL - 1, BARK["base"])
        canvas.rect(0, rail_top + BRIDGE_RAIL, TILE, 1, OUTLINE)
    for y in range(bottom + BRIDGE_RAIL + 1, TILE):              # shadow on the water
        for x in range(TILE):
            canvas.put(x, y, SHADOW)
    for side, has_post in (("west", west_post), ("east", east_post)):
        if not has_post:
            continue
        x0 = 0 if side == "west" else TILE - BRIDGE_POST
        for rail_top in (top - BRIDGE_RAIL, bottom):
            canvas.rect(x0, rail_top - 2, BRIDGE_POST, BRIDGE_RAIL + 3, OUTLINE)
            canvas.rect(x0 + 1, rail_top - 1, BRIDGE_POST - 2, BRIDGE_RAIL + 1, BARK["shadow"])
            canvas.put(x0 + 1, rail_top - 1, BARK["accent"])
    return canvas


def build_bridge():
    """prop_bridge.png: an east-west bridge deck in three 32x32 pieces side by side: the west
    end (posts on the west side), the middle, and the east end (posts on the east side)."""
    sheet = Canvas(TILE * 3, TILE)
    pieces = ((True, False), (False, False), (False, True))
    for i, (west, east) in enumerate(pieces):
        sheet.image.paste(bridge_piece(west, east, 700 + i).image, (i * TILE, 0))
    return sheet


def build():
    TILES_OUT.mkdir(parents=True, exist_ok=True)
    WORLD_OUT.mkdir(parents=True, exist_ok=True)
    atlas, tiles = build_ground()
    art_lock.save(atlas.image, TILES_OUT / "tile_ground.png")
    water, water_tiles = build_water()
    art_lock.save(water.image, TILES_OUT / "tile_water.png")
    sway, sway_tiles = build_sway()
    art_lock.save(sway.image, TILES_OUT / "tile_grass_sway.png")
    (TILES_OUT / "ground_tileset.tres").write_text(tileset_text(tiles, water_tiles, sway_tiles), newline="\n")
    art_lock.save(build_stairs().image, TILES_OUT / "tile_stairs.png")
    art_lock.save(build_cliff().image, TILES_OUT / "tile_cliff.png")
    art_lock.save(build_trees().image, WORLD_OUT / "prop_trees.png")
    art_lock.save(tree_shadow().image, WORLD_OUT / "prop_tree_shadow.png")
    art_lock.save(build_house().image, WORLD_OUT / "prop_house.png")
    art_lock.save(build_fence().image, WORLD_OUT / "prop_fence.png")
    art_lock.save(build_bridge().image, WORLD_OUT / "prop_bridge.png")


if __name__ == "__main__":
    build()
    print(f"Tiles written to {TILES_OUT} and trees to {WORLD_OUT}")
