"""Builds the world tiles: grass, dark grass, dirt paths, stairs, cliff faces and trees.

Run from anywhere:  python tools/sprite_gen/build_tiles.py
Overwrites, in assets/sprites/tiles/:
  ground.png           32x32 ground tiles (grass and dark grass with their variants,
                       the 47 dirt path tiles and the 47 dark grass edge tiles)
  ground_tileset.tres  the Godot TileSet for ground.png, with terrains set up so
                       Godot's terrain painting picks the right edge tile by itself
  stairs.png           stone stairs for the four ramp directions (32x48 each)
  cliff.png            the front face of a raised block, one 32x16 segment per level
                       (top, middle, one-level and bottom segments)
and in assets/sprites/world/:
  trees.png            a leafy tree and a pine (64x80 each)
  tree_shadow.png      the soft shadow under a tree
Used in Godot by TerrainPainter (scripts/world/), TreeProp and the Gym. See
Documentation/WorldArt.md for the tile layout and how to add tiles.
"""
from pathlib import Path
import random

from PIL import Image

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
GRASS = tones("#7fb356", "#68984a", "#9fcb6c", "#4f7d3b")
DARK_GRASS = tones("#55904a", "#467c40", "#6aa65a", "#33602f")
DIRT = tones("#c79f6c", "#a88052", "#dcbb8a", "#8a6640")
STONE = tones("#b6ae9e", "#918a7c", "#d2cbbb", "#6c665c")
CLIFF = tones("#8c6b4b", "#6e5139", "#a6855f", "#4e3a2b")
BARK = tones("#7a5234", "#5c3a22", "#9a6a40", "#3f2616")
LEAVES = tones("#4f9446", "#3b7639", "#6fb35a", "#2a5a2e")
PINE = tones("#3d7c52", "#2d6142", "#59a065", "#1f4733")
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
TERRAIN_GRASS, TERRAIN_PATH, TERRAIN_DARK_GRASS = 0, 1, 2
TERRAIN_INFO = [("Grass", "#7fb356"), ("Dirt path", "#c79f6c"), ("Dark grass", "#55904a")]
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


def add_strands(canvas, colors, x, y):
    """A clump of tall grass blades sticking up, dark with lit tips on the left blades."""
    canvas.stamp(x, y, STRANDS, {"x": colors["detail"]})
    canvas.put(x + 1, y, colors["accent"])
    canvas.put(x, y + 2, colors["accent"])


FLOWER = [".p.", "pcq", ".q."]


def add_flower(canvas, colors, petals, x, y):
    """A small flower: a plus of petals (shadow tone on the right and bottom), gold middle,
    a stem and a leaf below."""
    light, dark = petals
    canvas.stamp(x, y, FLOWER, {"p": light, "q": dark, "c": FLOWER_CENTRE})
    canvas.put(x + 1, y + 3, colors["detail"])
    canvas.put(x + 1, y + 4, colors["detail"])
    canvas.put(x + 2, y + 4, colors["shadow"])


def grass_set(colors, seed):
    """The full grass tiles of one colour: two plain, then the decorated ones."""
    plain = [grass_texture(colors, seed + i) for i in range(2)]
    strands = grass_texture(colors, seed + 10, tufts=4)
    add_strands(strands, colors, 6, 9)
    add_strands(strands, colors, 19, 19)
    one_flower = grass_texture(colors, seed + 11, tufts=5)
    add_flower(one_flower, colors, FLOWER_WHITE, 14, 12)
    two_flowers = grass_texture(colors, seed + 12, tufts=4)
    add_flower(two_flowers, colors, FLOWER_WHITE, 8, 8)
    add_flower(two_flowers, colors, FLOWER_PINK, 20, 18)
    pink_flower = grass_texture(colors, seed + 13, tufts=5)
    add_flower(pink_flower, colors, FLOWER_PINK, 17, 10)
    blue_flower = grass_texture(colors, seed + 14, tufts=5)
    add_flower(blue_flower, colors, FLOWER_BLUE, 9, 17)
    strands_flower = grass_texture(colors, seed + 15, tufts=4)
    add_strands(strands_flower, colors, 18, 7)
    add_flower(strands_flower, colors, FLOWER_WHITE, 8, 19)
    decorated = [strands, one_flower, two_flowers, pink_flower, blue_flower]
    return plain, decorated, strands_flower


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


def edge_tile(mask, inner, outer, style):
    """One of the 47 edge tiles: the inner terrain (inner canvas) with the outer terrain's
    fringe on every side (and corner) whose neighbour is a different terrain. style
    (EDGE_STYLES) gives the edge colours: the fringe is lit along its top edge and shaded
    along its underside, the inner terrain gets a dark line where the two meet, and a few
    blade tips poke out of the fringe."""
    canvas = Canvas(TILE, TILE)
    cover = [[fringe_cover(mask, x, y) for x in range(TILE)] for y in range(TILE)]

    def covered(x, y):
        if 0 <= x < TILE and 0 <= y < TILE:
            return cover[y][x]
        return False

    for y in range(TILE):
        for x in range(TILE):
            if cover[y][x]:
                color = outer.get(x, y)
                if not covered(x, y + 1) and y + 1 < TILE:
                    color = style["fringe_bottom"]   # underside of the fringe: shaded
                elif not covered(x, y - 1) and y > 0:
                    color = style["fringe_top"]      # top edge of the fringe: lit
            else:
                color = inner.get(x, y)
                if any(covered(x + dx, y + dy) for dx, dy in ((0, -1), (-1, 0), (1, 0))):
                    color = style["inner_edge"]      # where the fringe meets the inner terrain
                elif covered(x, y + 1):
                    color = style["inner_edge"]
            canvas.put(x, y, color)
    # Blade tips poking out of the fringe into the inner terrain, every few pixels.
    rng = random.Random(mask * 7 + style["seed"])
    for y in range(1, TILE - 1):
        for x in range(1, TILE - 1):
            if cover[y][x] or not covered(x, y - 1) or covered(x, y + 1):
                continue
            if rng.random() < 0.18:
                canvas.put(x, y, style["tip"])
    return canvas


EDGE_STYLES = {
    "path": {"fringe_top": GRASS["accent"], "fringe_bottom": GRASS["shadow"],
             "inner_edge": DIRT["shadow"], "tip": GRASS["shadow"], "seed": 1},
    "dark": {"fringe_top": GRASS["accent"], "fringe_bottom": GRASS["shadow"],
             "inner_edge": DARK_GRASS["detail"], "tip": DARK_GRASS["detail"], "seed": 2},
}


# ---------------------------------------------------------------- ground atlas

def build_ground():
    """Lays out ground.png and returns it with the tile list for the TileSet:
    (column, row, terrain, mask or None for a full tile, probability)."""
    grass_plain, grass_deco, grass_extra = grass_set(GRASS, 100)
    dark_plain, dark_deco, dark_extra = grass_set(DARK_GRASS, 200)
    rows = 2 + 6 + 6
    atlas = Canvas(TILE * ATLAS_COLUMNS, TILE * rows)
    tiles = []

    def place(canvas, column, row, terrain, mask, probability):
        atlas.image.paste(canvas.image, (column * TILE, row * TILE))
        tiles.append((column, row, terrain, mask, probability))

    # Rows 0 and 1: full grass and full dark grass (two plain, six decorated).
    for row, (plain, deco, extra, terrain) in enumerate(((grass_plain, grass_deco, grass_extra, TERRAIN_GRASS),
                                                          (dark_plain, dark_deco, dark_extra, TERRAIN_DARK_GRASS))):
        for column, canvas in enumerate(plain):
            place(canvas, column, row, terrain, None, PLAIN_PROBABILITY)
        for column, canvas in enumerate(deco + [extra]):
            place(canvas, len(plain) + column, row, terrain, None, DECORATION_PROBABILITY)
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


def tileset_text(tiles):
    """The ground_tileset.tres: one atlas source, one terrain set (Match Corners and Sides)
    with three terrains. Full tiles have every peering bit set to their terrain; edge tiles
    have their terrain where the neighbour is the same and grass where it isn't."""
    lines = ['[gd_resource type="TileSet" load_steps=3 format=3]', "",
             '[ext_resource type="Texture2D" path="res://assets/sprites/tiles/ground.png" id="1_ground"]', "",
             '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_ground"]',
             'texture = ExtResource("1_ground")',
             "texture_region_size = Vector2i(32, 32)"]
    for column, row, terrain, mask, probability in tiles:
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
    lines += ["", "[resource]", "tile_size = Vector2i(32, 32)",
              "terrain_set_0/mode = 0"]
    for index, (name, color) in enumerate(TERRAIN_INFO):
        r, g, b, _ = hex_color(color)
        lines.append(f'terrain_set_0/terrain_{index}/name = "{name}"')
        lines.append(f"terrain_set_0/terrain_{index}/color = Color({r / 255:.3f}, {g / 255:.3f}, {b / 255:.3f}, 1)")
    lines.append('sources/0 = SubResource("TileSetAtlasSource_ground")')
    return "\n".join(lines) + "\n"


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
    """stairs.png: north, south, east and west stairs side by side, 32x48 each."""
    east = stairs_east()
    west = Canvas(TILE, STAIR_HEIGHT)
    west.image = east.image.transpose(Image.FLIP_LEFT_RIGHT)
    sheet = Canvas(TILE * 4, STAIR_HEIGHT)
    for index, canvas in enumerate((stairs_north(), stairs_south(), east, west)):
        sheet.image.paste(canvas.image, (index * TILE, 0))
    return sheet


# ---------------------------------------------------------------- cliff faces

SEGMENT = 16
CLIFF_ROCKS = [(4, 6), (13, 9), (22, 5), (27, 11), (8, 12), (17, 3)]


CLIFF_FOOT_TUFTS = [(1, "x.x"), (6, "x.x.x"), (13, "x.x"), (19, "x...x"), (26, "x.x")]


def cliff_segment(seed, grass_lip, foot):
    """One level of a raised block's front face: packed earth with stones and a dark strata
    line. The top segment has a lip of grass hanging over its edge; the bottom segment (foot)
    is shaded where it meets the ground, with grass growing up against it, so the cliff
    sits in the grass instead of stopping on a hard line."""
    rng = random.Random(seed)
    canvas = Canvas(TILE, SEGMENT, CLIFF["base"])
    canvas.rect(0, 10, TILE, 1, CLIFF["shadow"])
    for x, y in CLIFF_ROCKS:
        x = (x + rng.randint(-2, 2)) % (TILE - 3)
        canvas.stamp(x, y, ["ab", "bc"], {"a": CLIFF["accent"], "b": CLIFF["shadow"], "c": CLIFF["detail"]})
    if grass_lip:
        for x in range(TILE):
            drop = 2 + (1 if FRINGE_WOBBLE[x] > 0 else 0) + (1 if x % 7 == 3 else 0)
            for y in range(drop):
                canvas.put(x, y, GRASS["base"])
            canvas.put(x, drop - 1, GRASS["shadow"])
            canvas.put(x, drop, CLIFF["detail"])
        canvas.rect(0, 0, TILE, 1, GRASS["accent"])
    if foot:
        # Grass covers the bottom two rows, with blades poking up into a dark contact
        # line: the mirror of the grassy lip at the top.
        for x in range(TILE):
            height = 2 + (1 if FRINGE_WOBBLE[(x + 9) % TILE] > 0 else 0)
            for y in range(SEGMENT - height, SEGMENT):
                canvas.put(x, y, GRASS["base"])
            canvas.put(x, SEGMENT - height - 1, CLIFF["detail"])
        for x, tuft in CLIFF_FOOT_TUFTS:
            for dx, ch in enumerate(tuft):
                if ch == "x":
                    canvas.put(x + dx, SEGMENT - 5, GRASS["base"])
                    canvas.put(x + dx, SEGMENT - 4, GRASS["base"])
    return canvas


RIM = 4   # width of the cliff rim around a raised top, in pixels


def cliff_rim(side):
    """A 32x32 overlay for a raised block's grass top: the rim along one side where the
    ground drops away. Navy outline on the outside, then a band of earth (the cliff's edge,
    lit on the back and left, shaded on the right), then a wobbly grass lip, so the top reads
    as the top of a cliff and not as flat grass. side: "back", "left", "right", or
    "corner_left" / "corner_right" for the small notch of an inner back corner."""
    canvas = Canvas(TILE, TILE)
    earth = {"back": (CLIFF["accent"], CLIFF["base"]), "left": (CLIFF["accent"], CLIFF["base"]),
             "right": (CLIFF["detail"], CLIFF["shadow"])}

    def put(across, along, color):
        """across: 0 at the outer edge, going in; along: position along the edge."""
        if side == "back":
            canvas.put(along, across, color)
        elif side == "left":
            canvas.put(across, along, color)
        else:
            canvas.put(TILE - 1 - across, along, color)

    if side.startswith("corner"):
        x0 = 0 if side == "corner_left" else TILE - RIM
        for y in range(RIM):
            for x in range(RIM):
                lx = x if side == "corner_left" else RIM - 1 - x
                if lx + y < RIM - 1:
                    color = OUTLINE if lx == 0 or y == 0 else CLIFF["base"]
                    canvas.put(x0 + x, y, color)
                elif lx + y == RIM - 1:
                    canvas.put(x0 + x, y, GRASS["shadow"])
        return canvas
    outer, inner = earth[side]
    for along in range(TILE):
        put(0, along, OUTLINE)
        put(1, along, outer)
        put(2, along, inner)
        lip = FRINGE_WOBBLE[along] > 0
        put(3, along, inner if lip else GRASS["shadow"])
        if lip:
            put(4, along, GRASS["shadow"])
    return canvas


RIM_SIDES = ["back", "left", "right", "corner_left", "corner_right"]


def build_cliff():
    """cliff.png. Top row, 32x16 frames: 0 top segment (grass lip), 1 middle segment, 2 a
    one-level face (lip and foot), 3 bottom segment (foot). Below it, 32x32 frames: the rims
    of a raised top, in RIM_SIDES order."""
    sheet = Canvas(TILE * len(RIM_SIDES), SEGMENT + TILE)
    for frame, (lip, foot) in enumerate(((True, False), (False, False), (True, True), (False, True))):
        sheet.image.paste(cliff_segment(1 + frame % 2, lip, foot).image, (frame * TILE, 0))
    for frame, side in enumerate(RIM_SIDES):
        sheet.image.paste(cliff_rim(side).image, (frame * TILE, SEGMENT))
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
    """trees.png: the leafy tree and the pine side by side, 64x80 each."""
    sheet = Canvas(TREE_W * 2, TREE_H)
    sheet.image.paste(leafy_tree().image, (0, 0))
    sheet.image.paste(pine_tree().image, (TREE_W, 0))
    return sheet


def build():
    TILES_OUT.mkdir(parents=True, exist_ok=True)
    WORLD_OUT.mkdir(parents=True, exist_ok=True)
    atlas, tiles = build_ground()
    atlas.image.save(TILES_OUT / "ground.png")
    (TILES_OUT / "ground_tileset.tres").write_text(tileset_text(tiles), newline="\n")
    build_stairs().image.save(TILES_OUT / "stairs.png")
    build_cliff().image.save(TILES_OUT / "cliff.png")
    build_trees().image.save(WORLD_OUT / "trees.png")
    tree_shadow().image.save(WORLD_OUT / "tree_shadow.png")


if __name__ == "__main__":
    build()
    print(f"Tiles written to {TILES_OUT} and trees to {WORLD_OUT}")
