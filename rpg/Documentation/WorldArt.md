# World Art

The art of the world itself: ground tiles (grass, dark grass, dirt paths), stairs, cliff faces and trees, the generator that draws them, and how the game and the editor use them. The rules every piece of art follows (outline, shading, palette) are in [ArtStyle.md](ArtStyle.md); the grid, height levels and draw order are in [World.md](World.md).

**First pass (2026-12-11).** Built on the owner's request ("add some depth into the world art": grass, dirt paths, stairs, darker grass, grass with one flower, two flowers and strands sticking up, then trees). Choices marked *working choice* were Claude's and are listed at the bottom to confirm.

## Files

| File | What it is | Made by |
|---|---|---|
| `assets/sprites/tiles/ground.png` | Every 32×32 ground tile (layout below) | `tools/sprite_gen/build_tiles.py` |
| `assets/sprites/tiles/ground_tileset.tres` | The Godot `TileSet` for `ground.png`, with terrains for editor painting | same script |
| `assets/sprites/tiles/stairs.png` | Stone stairs for ramps, one 32×48 frame per direction | same script |
| `assets/sprites/tiles/cliff.png` | Top row: front face of a raised block, 32×16 segments (top, middle, one-level, bottom). Below: 32×32 rim overlays for raised tops (back, left, right, two inner corners) | same script |
| `assets/sprites/world/trees.png` | Leafy tree and pine, 64×80 each | same script |
| `assets/sprites/world/tree_shadow.png` | Soft navy oval under a tree | same script |
| `scripts/world/terrain_painter.gd` | `TerrainPainter`: picks ground tiles from the terrains in code | — |
| `scripts/world/tree_prop.gd`, `scenes/world/tree.tscn` | `TreeProp`: a tree you walk behind, with a solid trunk | — |

All the art is generated: change the script and rerun it, don't paint over the PNGs (they're overwritten).

```
python tools/sprite_gen/build_tiles.py
```

## Environment colours

Each set has the four tones of ArtStyle.md (base, shadow, accent, detail). The ground is a little softer and less saturated than clothes, so characters stand out against it (*working choice*). Source of truth: the top of `build_tiles.py`.

| Set | base | shadow | accent | detail | Used for |
|---|---|---|---|---|---|
| Grass | `#7fb356` | `#68984a` | `#9fcb6c` | `#4f7d3b` | grass, block tops, grass lips |
| Dark grass | `#55904a` | `#467c40` | `#6aa65a` | `#33602f` | dark (taller) grass |
| Dirt | `#c79f6c` | `#a88052` | `#dcbb8a` | `#8a6640` | dirt paths |
| Stone | `#b6ae9e` | `#918a7c` | `#d2cbbb` | `#6c665c` | stairs |
| Cliff | `#8c6b4b` | `#6e5139` | `#a6855f` | `#4e3a2b` | block faces |
| Bark | `#7a5234` | `#5c3a22` | `#9a6a40` | `#3f2616` | tree trunks |
| Leaves | `#4f9446` | `#3b7639` | `#6fb35a` | `#2a5a2e` | leafy tree |
| Pine | `#3d7c52` | `#2d6142` | `#59a065` | `#1f4733` | pine |

Flowers use the fixed eye-glint white `#fffbf0` (shade `#d8d0c0`), the pink cloth tones `#e8909c` / `#bd6878`, a blue `#8fa8e0` / `#6680bf`, and the gold `#eac45c` for their middles.

**Outline:** things that stand (trees, and stair cheeks) get the navy `#23233d` outline like characters. Flat ground doesn't, so tiles don't show a grid; where two grounds meet, the grass edge is lit along its top and shaded along its underside, with a dark line on the dirt (or dark grass) beside it (*working choice*).

## Ground tiles

`ground.png` is 8 tiles wide:

| Rows | Tiles |
|---|---|
| 0 | Grass: 2 plain, then grass strands, one white flower, two flowers (white and pink), a pink flower, a blue flower, strands with a flower |
| 1 | Dark grass, the same eight |
| 2–7 | Dirt path: the 47 edge tiles, then a second full dirt tile with more pebbles |
| 8–13 | Dark grass edges: the 47 edge tiles (light grass around the dark), then a second full dark grass tile |

**Edges (the 47-tile layout).** A path or dark grass cell carries its own border: where a neighbour (side or corner) is a different ground, grass reaches about 5 px into the cell, with a wobbly edge and a few blade tips. Grass cells are always plain full tiles. So a path is exactly as wide as the cells marked as path, and a one-cell path is about 22 px of dirt. A corner only matters when both sides next to it are the same ground, which leaves 47 combinations per ground.

**Decorations.** Flowers and strands are just more full grass tiles: in the tile set they have a probability of 0.06 against 1.0 for plain grass, so about one grass cell in seven gets one. Change `DECORATION_PROBABILITY` in the script to change that.

**Dark grass next to a path:** there's only a light grass edge for each, so the Gym tells the dark grass to treat path cells as its own (`TerrainPainter.joins`) and only the path's edge shows between them. A dirt path with a dark grass edge would need its own 47 tiles.

### Painting in the editor

`ground_tileset.tres` has one terrain set (mode **Match Corners and Sides**) with three terrains: 0 Grass, 1 Dirt path, 2 Dark grass. Add a `TileMapLayer`, give it this tile set, open the **Terrains** tab and paint: Godot picks the edge tiles and scatters the flowers by itself. Checked: Godot's own terrain painting picks the same tiles as `TerrainPainter`.

### Painting in code: `TerrainPainter`

For levels built from data (the Gym's text layout), `TerrainPainter` (`scripts/world/terrain_painter.gd`) does the same in code: `TerrainPainter.new(tile_set)` reads every tile's terrain and peering bits once; `paint(layer, cells, terrain_at)` fills a `TileMapLayer`, where `terrain_at` is `func(cell) -> int` (-1 leaves a cell empty). A cell's flower or plain tile comes from its position, so the same layout always looks the same. `pick_tile()`, `get_texture()` and `get_region()` give single tiles for drawing elsewhere (block tops).

## Stairs

Ramps (World.md → "Height levels") are drawn as stone stairs from `stairs.png`, frames left to right: going up north, south, east, west (*working choice*: every ramp is a stair now; the rules didn't change).

- **North:** four steps, each a lit tread over a shaded riser, with low stone cheeks on both sides (fills 32×48).
- **South:** seen from above only the treads show (the top 32×16 of its frame); the face under the high end is the cliff, as for any block.
- **East and west:** a sloped strip of treads and, under the high side, a triangle of stone wall, laid out in the frame exactly where they're drawn.

`GymBlockBuilder` stretches each frame over the ramp's shape (`STAIRS_UVS`). The art is drawn for the default 16 px `level_height`; other heights stretch it.

## Cliff faces and block tops

Outdoor raised blocks (`#`, `1`–`9`, ledges) are grassy earth cliffs (*working choice*):
- **Top:** a full grass tile (picked by `TerrainPainter` like the ground). On each side that drops away (back, left, right; the front has the face) a **cliff rim** is laid over it: the navy outline on the outside, a band of earth (lit on the back and left, shaded on the right) and a wobbly grass lip, plus a small notch in inner back corners. So a raised top reads as the top of a cliff and not as flat grass (owner's feedback, 2026-12-11: plain green edges made it look like walking on top when walking behind). Ledges keep their gold lip.
- **Cast shadow:** light comes from the left, so a block casts a see-through navy strip on the floor along its right side, 5 px wide per level of drop (`CLIFF_SHADOW_PER_LEVEL`). It sits on the floor, under everything that stands.
- **Face:** one `cliff.png` segment per level, with a dark seam between segments. Frames: 0 the top segment (grass hanging over its edge), 1 a middle segment (plain earth and stones), 2 a face one level high (lip and foot), 3 the bottom segment. The foot is covered by grass growing up against the cliff, with blades poking into a dark contact line, so the cliff stands in the grass instead of ending on a hard line (owner's feedback, 2026-12-11).
- **Open ends:** where a face stops (the cell beside it has no face at that level), a 1 px navy outline runs down its end, stopping above the grass at the foot.

Building walls (`B`) keep their placeholder colours until there's building art.

## Trees

`scenes/world/tree.tscn` (root `TreeProp`, `scripts/world/tree_prop.gd`), with `variant` **Leafy** or **Pine** picking the frame of `trees.png`.

- **Size:** 64×80 frames. The trunk meets the ground on row 77 of the frame; the crown overhangs the cells around the tree's own cell by about one cell on each side and two above.
- **Depth:** the tree y-sorts by its trunk base (the middle of its cell), like everything else in the map. A character south of the trunk draws in front of the whole tree; one north of it walks behind the crown. The node sits `feet_offset` (14 px) above the trunk base, the same as a character above its feet, and its sprite stays at the node's origin (only its offset moves) so the see-through shader reads its sort point.
- **Solid:** only the trunk (`get_solids()`, 10×6 px for the leafy tree, 6×5 for the pine), so characters stop at the trunk and walk freely under the crown.
- **See-through circle:** the tree counts as 4 levels high, so the circle fades its crown around a player behind it, also from a raised block.
- **Shadow:** `tree_shadow.png` under the trunk, below everything that stands (z_index -1 relative to the tree).
- **Wind sway:** none yet.

## Adding art

- **A new grass decoration:** draw it in `grass_set()` (and it appears for dark grass too), keep `ground.png` 8 tiles wide (rows 0 and 1 are full), rerun.
- **A new ground (sand, stone path):** a new terrain in `TERRAIN_INFO`, a texture function, 47 edge tiles with `edge_tile()` and 6 more rows in `build_ground()`, then a value in `GymLayout.Ground` and a layout symbol.
- **A new tree:** a drawing function, a frame in `build_trees()` (widen the sheet), a `TreeProp.Variant` with its trunk size, a layout symbol in `GymLayout.TREE_CHARS`, and `hframes` in `tree.tscn`.

## Working choices to confirm (TBD)

Claude made these to get a first pass in; the owner should confirm or change them:
1. The environment palette above, and keeping ground softer than characters.
2. No outline on flat ground; outlines only on things that stand.
3. Every ramp drawn as stone stairs.
4. Outdoor raised blocks drawn as grass-topped earth cliffs.
5. Edges carried inside the path and dark grass cells (47-tile layout), about 5 px deep.
6. About one grass cell in seven decorated.
7. Trees take one cell, only the trunk is solid, the see-through circle fades them; trees stand on floor height only (not on raised blocks) for now.
8. Folders: `assets/sprites/tiles/` (with the tile set next to its texture) and `assets/sprites/world/` for props.

Still open: indoor floor and building art, water, more trees and bushes, wind sway, seasons or time-of-day tints.
