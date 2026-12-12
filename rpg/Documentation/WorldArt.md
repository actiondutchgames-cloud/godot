# World Art

The art of the world itself: ground tiles (grass, dark grass, dirt paths, water), stairs, cliff faces, trees, houses and fences, the generator that draws them, and how the game and the editor use them. The rules every piece of art follows (outline, shading, palette) are in [ArtStyle.md](ArtStyle.md); the grid, height levels and draw order are in [World.md](World.md).

**First pass (2026-12-11).** Built on the owner's request ("add some depth into the world art": grass, dirt paths, stairs, darker grass, grass with one flower, two flowers and strands sticking up, then trees). Choices marked *working choice* were Claude's and are listed at the bottom to confirm.

## Files

| File | What it is | Made by |
|---|---|---|
| `assets/sprites/tiles/tile_ground.png` | Every 32×32 ground tile (layout below) | `tools/sprite_gen/build_tiles.py` |
| `assets/sprites/tiles/tile_water.png` | The water tiles (sunken, with banks), each followed by its ripple frames (layout under "Water") | same script |
| `assets/sprites/tiles/tile_grass_sway.png` | The decorated grass tiles (tall grass, flowers), each followed by its sway frames (layout under "Swaying grass") | same script |
| `assets/sprites/tiles/ground_tileset.tres` | The Godot `TileSet` for `tile_ground.png` (source 0), `tile_water.png` (source 1, animated) and `tile_grass_sway.png` (source 2, animated), with terrains for editor painting | same script |
| `assets/sprites/tiles/tile_stairs.png` | Stone stairs for ramps, one 32×48 frame per direction | same script |
| `assets/sprites/tiles/tile_cliff.png` | Top four rows: front face of a raised block, 32×16 segments (columns: top and one-level segments with a grass or earth lip, middle, bottom; rows: no open end, left end, right end, both). Below: 32×32 overlays for raised tops (the sixteen combinations of back, left, right and front rims, two inner corner notches, a ledge's grass lip for back, left and right, then the wide curves for inner front corners, left and right) | same script |
| `assets/sprites/world/prop_trees.png` | Leafy tree and pine, 64×80 each | same script |
| `assets/sprites/world/prop_trees_rustle.png` | The trees again, each with its leaf-rustle frames (what the game shows) | `tools/sprite_gen/build_tree_rustle.py`, from `prop_trees.png` |
| `assets/sprites/world/prop_tree_shadow.png` | Soft navy oval that used to sit under a tree. Unused since trees cast moving shadows (DayNight.md) | same script |
| `assets/sprites/world/prop_house.png` | House walls, wall top, indoor floor, roof and door (layout under "Houses") | same script |
| `assets/sprites/world/prop_fence.png` | Fence post, rails and gate panel (layout under "Fences and gates") | same script |
| `assets/sprites/world/prop_bridge.png` | An east-west bridge deck in three 32×32 pieces (layout under "Bridges") | same script |
| `assets/sprites/world/prop_training_dummy.png` | A straw training dummy on a post, one 32×48 frame ("Training dummy") | `tools/sprite_gen/build_training_dummy.py` |
| `scripts/world/terrain_painter.gd` | `TerrainPainter`: picks ground tiles from the terrains in code | — |
| `scripts/world/tree_prop.gd`, `scenes/world/tree.tscn` | `TreeProp`: a tree you walk behind, with a solid trunk | — |
| `scripts/world/training_dummy.gd`, `scenes/world/training_dummy.tscn` | `TrainingDummy`: a combat target with a solid foot | — |

All the art is generated: change the script and rerun it, don't paint over the PNGs (they're overwritten).

```
python tools/sprite_gen/build_tiles.py
```

## Environment colours

Each set has the four tones of ArtStyle.md (base, shadow, accent, detail). The ground is a little softer and less saturated than clothes, so characters stand out against it (*working choice*). Source of truth: the top of `build_tiles.py`.

| Set | base | shadow | accent | detail | Used for |
|---|---|---|---|---|---|
| Grass | `#6aa945` | `#538f3c` | `#a3c75a` | `#3b7244` | grass, block tops, grass lips |
| Dark grass | `#4b8a45` | `#3d763f` | `#63a050` | `#2d5a3a` | dark (taller) grass |
| Dirt / sand | `#eda76a` | `#cf874f` | `#fdc58d` | `#a3603c` | dirt paths, and the sand band round every cliff top |
| Stone | `#b6ae9e` | `#918a7c` | `#d2cbbb` | `#6c665c` | stairs |
| Cliff | `#b46a5a` | `#8f5056` | `#cb8a6e` | `#5c3039` | block faces (warm red earth; shadow: the long streaks) |
| Bark | `#7a5234` | `#5c3a22` | `#9a6a40` | `#3f2616` | tree trunks |
| Leaves | `#4f9446` | `#3b7639` | `#6fb35a` | `#2a5a2e` | leafy tree |
| Pine | `#3d7c52` | `#2d6142` | `#59a065` | `#1f4733` | pine |
| Water | `#5f9fc6` | `#4a82af` | `#9fd0e6` | `#3a6a94` | water (shadow: the bank's shadow on it; accent: ripples) |
| Plaster | `#e6d9bc` | `#cdbd98` | `#f4ecd6` | `#a8966f` | house walls |
| Timber | `#6b4630` | `#523422` | `#87593b` | `#382114` | house framing, wall tops, door frame |
| Roof | `#a8513b` | `#87402f` | `#c66e50` | `#5e2a20` | roof shingles (the back slope uses a darker set, `#87402f` base) |
| Plank | `#b08657` | `#97714a` | `#c89e6c` | `#6e5034` | indoor floor, door |
| Glass | `#5d7fa6` | `#46658a` | `#b4d0e6` | `#2f4766` | windows |

House footings use the Stone set; fences and gates use Bark; the door's straps are iron `#4a4a58`.

Flowers use the fixed eye-glint white `#fffbf0` (shade `#d8d0c0`), the pink cloth tones `#e8909c` / `#bd6878`, a blue `#8fa8e0` / `#6680bf`, and the gold `#eac45c` for their middles.

**Outline:** things that stand (trees, and stair cheeks) get the navy `#23233d` outline like characters. Flat ground doesn't, so tiles don't show a grid; where two grounds meet, the grass edge is lit along its top and shaded along its underside, with a dark line on the dirt (or dark grass) beside it (*working choice*).

## Ground tiles

`tile_ground.png` is 8 tiles wide:

| Rows | Tiles |
|---|---|
| 0 | Grass: 2 plain (the decorated ones moved to `tile_grass_sway.png`; columns 2–7 are empty) |
| 1 | Dark grass: 2 plain |
| 2–7 | Dirt path: the 47 edge tiles, then a second full dirt tile with more pebbles |
| 8–13 | Dark grass edges: the 47 edge tiles (light grass around the dark), then a second full dark grass tile |

**Edges (the 47-tile layout).** A path or dark grass cell carries its own border: where a neighbour (side or corner) is a different ground, grass reaches about 5 px into the cell, with a wobbly edge and a few blade tips. Grass cells are always plain full tiles. So a path is exactly as wide as the cells marked as path, and a one-cell path is about 22 px of dirt. A corner only matters when both sides next to it are the same ground, which leaves 47 combinations per ground.

**Decorations.** Flowers and strands (grass strands, one white flower, two flowers, a pink flower, a blue flower, strands with a flower) are just more full grass tiles, in `tile_grass_sway.png` so they can sway: in the tile set they have a probability of 0.06 against 1.0 for plain grass, so about one grass cell in seven gets one. Change `DECORATION_PROBABILITY` in the script to change that.

### Swaying grass

Owner's ask (2026-12-11): some of the grass moves a little now and then, slowly and cheaply. The decorated tiles (tall grass and flowers, light and dark) are animated tiles: a still frame for 6 s, then a quick gust: the tips lean 1 px right (0.15 s), 2 px (0.25 s), 1 px (0.15 s) and back (`SWAY_LEANS`, `SWAY_DURATIONS`). Grass strands bend more at the top than at the root; a flower's head nods 1 px. Each tile on the map starts its cycle at a random time (tile animation mode "random start times"), so they don't move together (*working choice*). It's a tile animation, so it costs nothing per frame in script and needs no shader. Plain grass doesn't move.

`tile_grass_sway.png` is 8 tiles wide: two tiles per row, each followed by its 4 frames; the six grass tiles first, then the six dark grass ones. Raised block tops that pick a decorated tile show its still frame.

**Dark grass next to a path:** there's only a light grass edge for each, so the Gym tells the dark grass to treat path cells as its own (`TerrainPainter.joins`) and only the path's edge shows between them. A dirt path with a dark grass edge would need its own 47 tiles.

### Painting in the editor

`ground_tileset.tres` has one terrain set (mode **Match Corners and Sides**) with four terrains: 0 Grass, 1 Dirt path, 2 Dark grass, 3 Water. Add a `TileMapLayer`, give it this tile set, open the **Terrains** tab and paint: Godot picks the edge tiles and scatters the flowers by itself. Checked: Godot's own terrain painting picks the same tiles as `TerrainPainter`.

### Painting in code: `TerrainPainter`

For levels built from data (the Gym's text layout), `TerrainPainter` (`scripts/world/terrain_painter.gd`) does the same in code: `TerrainPainter.new(tile_set)` reads every tile's terrain and peering bits once, from every atlas source of the tile set; `paint(layer, cells, terrain_at)` fills a `TileMapLayer`, where `terrain_at` is `func(cell) -> int` (-1 leaves a cell empty). A cell's flower or plain tile comes from its position, so the same layout always looks the same. `pick_tile()` gives a single tile as a `Vector3i` (atlas x, y and source id), and `get_texture(tile)` and `get_region(tile)` let it be drawn elsewhere (block tops).

**The floor is one complete layer under everything raised** (owner, 2026-12-12: "the floor should be one tile and we overlay the next level on top of it"). Under a raised block or ramp, the Gym's ground layer paints the floor that carries on from the cells around it (`GymLayout.get_floor_ground()`: each raised cell takes the ground most of its four neighbours have, working inward from open floor; ties go to path or dark grass over grass, water never spreads under a block). `TerrainPainter.covered` marks those cells, and ground beside them draws no edge toward them, so a path running into a block runs on under it and shows through the top's rounded corners and rims instead of stopping in a grass edge. The same means a path or dark grass now runs right up to the foot of a cliff in front of it. Water keeps its bank against a cliff (`edged_under_cover`). A gate takes the ground of the cells it joins, so a path runs through it.

## Water

Owner's ask (2026-12-11): water slightly below the ground around it, with a small ripple. Rules (it blocks movement for now) are in World.md → "Water".

`tile_water.png` is 8 tiles wide: two water tiles per row, each followed by its ripple frames (`WATER_FRAMES`, 4). Rows 0–23 hold the 47 edge tiles in the same order as the dirt path's; the last row has two more full water tiles with other ripples (`WATER_VARIANTS`), picked as often as the plain one so open water doesn't repeat every cell. In the tile set every water tile animates through its frames, `WATER_FRAME_DURATION` (0.3 s) each; all water ripples in step.

**Sunken look** (*working choice*). Like a path, a water cell carries its own border: the grass reaches about 5 px into it on every side that borders other ground. Below the grass the ground drops a little to the water, and you see the earth bank (cliff colours) the way you'd see it from the camera:
- **North bank** (the side facing the camera): an earth face 4 px high (`BANK_HEIGHT`, a quarter of a level): shaded under the grass, a few pebbles, a dark wet line at the waterline.
- **West bank:** 2 px of shaded earth (it faces away from the light). **East bank:** 2 px of lit earth. **South bank:** only a 1 px earth lip shows under the grass edge, since its face points away from the camera.
- **Shadow:** the bank shades the water next to it on the north (2 rows) and west (1 column), since light comes from the top left.

**Ripples:** six per tile, scattered from the tile's seed and kept off its edges. Each is a short glint in the water's accent tone that widens, splits in two and is gone over the four frames, each starting at a different point, so the water shimmers in place instead of flowing. No outline on water (it's flat ground).

## Stairs

Ramps (World.md → "Height levels") are drawn as stone stairs from `tile_stairs.png`, frames left to right: going up north, south, east, west (*working choice*: every ramp is a stair now; the rules didn't change).

- **North:** four steps, each a lit tread over a shaded riser, with low stone cheeks on both sides (fills 32×48).
- **South:** seen from above only the treads show (the top 32×16 of its frame); the face under the high end is the cliff, as for any block.
- **East and west:** a sloped strip of treads and, under the high side, a triangle of stone wall, laid out in the frame exactly where they're drawn.

`GymBlockBuilder` stretches each frame over the ramp's shape (`STAIRS_UVS`). The art is drawn for the default 16 px `level_height`; other heights stretch it.

## Cliff faces and block tops

Outdoor raised blocks (`#`, `1`–`9`, ledges) are grassy earth cliffs (*working choice*):
- **Top:** a full grass tile (picked by `TerrainPainter` like the ground). On each side that drops away a **cliff rim** is laid over it, drawn from the cliff/river reference the owner gave (2026-12-12, style only): a **sand band** (`SAND_BAND`, 4 px) wraps the grass, its inner edge stepping in and out a pixel with dark green tufts and the odd sand speck on the grass side. Every rim is an edge you can't jump down, so every one starts with the **navy outline** (owner, 2026-12-12: keep the outline on ledges you can't jump down, so a curved corner runs on into the next edge's line). Along the **back** and **front** it runs straight, then the sand (on the front it sits between the sand and the face, whose top row is lit). The **left and right** drops have, from the outside in, the outline (wobbling out a pixel now and then), a 2 px **side wall** sliver of face (lit on the left, shaded on the right), then the sand. All the rims of one top are a single overlay (frame = 1 back + 2 left + 4 right + 8 front). At a **back corner** the band curves round (`RIM_CORNER_RADIUS`, 9 px; outside the curve the overlay is clear, and `GymBlockBuilder` cuts the top's grass tile away there too (`_get_cut_top`, also where the side outline wobbles in), so the floor below shows round the corner: a path running behind the block carries on there, owner 2026-12-12) and the side's wall narrows to nothing round the curve while the outline carries on unbroken into the back's. At a **front corner** the side's outline and wall run straight down into the face, and the front outline runs on to meet them. **Inner back corners** get a quarter ring joining the side rim of the top behind to the back rim of the top beside, the side's wall tapering away round it and the outline unbroken. **Inner front corners** get a wider curve (`FILLET_RADIUS`, 12 px): its own piece centred on the corner, with a little grass inside the curve over the top of the face, one outline running round the curve from the side into the front (`GymBlockBuilder._add_front_fillets`) (owner's feedback, 2026-12-11 and 2026-12-12: corners where levels meet should be smooth, and should turn into the other walls cleanly).
- **Cast shadow:** every outdoor block casts a shadow on the floor as tall as it is, which moves with the sun (DayNight.md → "Shadows"; it replaced the fixed 5 px strip on the right, 2026-12-11). It sits on the floor, under everything that stands.
- **Face:** one `tile_cliff.png` segment per level, warm red earth with long dark vertical **streaks** that run across segments with **no seam** between them, so a tall cliff reads as one wall. Frames: 0 the top segment with a grass lip, 1 a middle segment, 2 a face one level high with a grass lip and foot, 3 the bottom segment, 4 and 5 the top and one-level segments with a lit top row under the front rim. The **foot** ends on a navy outline row with grass tufts growing up against it.
- **Open ends:** where a face stops (the cell beside it has no face at that level), its segment comes from the row with that end open: a navy outline down the end that wobbles a pixel, with a lit (left) or shaded (right) column inside it continuing the rim's side wall, and the **bottom corner rounded** off (1, 2, 3 px cuts). An end is not open at an inner corner, where the raised ground beside it comes toward the camera: there the face just meets that top's rim (`GymBlockBuilder._is_open_face_end`).
- **Lips: grass where you can jump down, earth where you can't** (owner, 2026-12-11). A ledge's drop side has grass hanging over the edge: on the face's top segment for a south drop, or a grass lip overlay (navy outline, grass) in place of the rim for a north, west or east drop. Every other cliff face has an outlined sand rim along its front (a lit row on the face's top segment just under the outline), so the two read apart at a glance. No gold anywhere (the gold lip remains only on the placeholder blocks drawn without art).

Where a top's front edge meets an inner front corner, the face under it follows the same 12 px curve: each column of the face nearest the corner drops by the curve's depth at that column, and the bottom segment loses rows from its middle so its grassy foot stays on the ground (`GymBlockBuilder._add_curved_face`) (owner's feedback, 2026-12-11: the wall itself should curve, not only its lip).

## Houses

Owner's ask (2026-12-11): buildings in line with the quality of the water and terrain. Half-timbered houses (*working choice*): cream plaster between dark timber, on a stone footing, under a red shingle roof.

- **Walls:** one 32×16 segment per level, like cliffs. Every segment has a timber post at its left, so a long wall reads as framed bays. The top segment has a timber beam along its top; the bottom one a stone footing (two courses, dark contact line at the ground). A one-level wall has both. Open ends get a timber corner post and the navy outline (the same `_is_open_face_end` rule as cliffs). Every other bay of a building's south wall has a small four-pane window, never at a corner (`GymBlockBuilder._has_window`). No seam between house segments.
- **Wall tops** (seen when the roof is off): the timber top plate, boards running east–west. Their edges are dark timber.
- **Indoor floor:** warm boards running east–west, staggered joints, two variants in a checkerboard.
- **Roof** (`GymRoof`): the back slope in darker shingles, the front slope lit, a ridge cap between them, a fascia board along the eave with a 2 px see-through shadow on the wall below, and a navy outline round the gable ends. The shingle patch is 64×24 (four rows, every other row offset half a shingle, some shingles weathered darker or newer) so a big roof doesn't repeat every 32 px. The roof draws on whole map pixels so its tiles line up.
- **Door** (`DoorView`): four vertical boards, two iron straps and a brass ring, in a dark timber frame. As it swings, the art narrows with the panel and the outline is drawn round it.

`prop_house.png` (160×146): rows 0–3 are the wall segments, columns top, top with a window, middle, bottom, one-level; rows no open end, left, right, both (32×16 each). At y 64: the wall top and the two floor tiles (32×32). At y 96: the front shingles (64×24), the back shingles (64×24), then the ridge (32×6) and below it the eave (32×6). At y 120: the door panel (28×26). The Godot side reads these as `HOUSE_*` constants in `GymBlockBuilder`, the `*_REGION` constants in `GymRoof` and `DoorView`.

## Fences and gates

Fences and gates in bark-brown wood with the navy outline (*working choice*):
- **Post:** squared, lit on the left, a pointed cap and a darker damp foot (7×20 with its outline).
- **Rails:** two boards with an outline above and below, at the rail heights the solids use (5 and 11 px); toward a north or south neighbour, the boards are seen from above as a narrow strip. A fence draws its north rails behind the post and its south rails in front.
- **Gate:** two fence posts and a panel of five upright slats on two rails. Like the door, the panel narrows as it swings, with the outline round it.

`prop_fence.png` (32×34): post at (0, 0), east–west rails (16×10) at (8, 0), north–south rail (4×16) at (24, 0), gate panel (26×14) at (0, 20). The fence's solids (`GymFence.get_solids`) didn't change.

## Bridges

Owner's ask (2026-12-12): a bridge to cross the Gym's river. `prop_bridge.png` (96×32) is an east-west bridge deck seen from above, in three 32×32 pieces left to right: the **west end**, the **middle** and the **east end** (`build_bridge()`). Planks (house plank colours) run north-south between two side rails (bark colours, outlined); the ends have a post on each rail; under the south rail the bridge casts a soft shadow on the water. It's drawn flat on the ground layer, over the water and under shadows and characters (*working choice*: low rails you walk between, nothing to walk behind). A one-cell bridge uses the west end. North-south bridges would need their own pieces (TODO).

## Trees

`scenes/world/tree.tscn` (root `TreeProp`, `scripts/world/tree_prop.gd`), with `variant` **Leafy** or **Pine** picking the row of `prop_trees_rustle.png` (the tree of `prop_trees.png` and its rustle frames).

- **Size:** 64×80 frames. The trunk meets the ground on row 77 of the frame; the crown overhangs the cells around the tree's own cell by about one cell on each side and two above.
- **Depth:** the tree y-sorts by its trunk base (the middle of its cell), like everything else in the map. A character south of the trunk draws in front of the whole tree; one north of it walks behind the crown. The node sits `feet_offset` (14 px) above the trunk base, the same as a character above its feet, and its sprite stays at the node's origin (only its offset moves) so the see-through shader reads its sort point.
- **Solid:** only the trunk (`get_solids()`, 10×6 px for the leafy tree, 6×5 for the pine), so characters stop at the trunk and walk freely under the crown.
- **See-through circle:** the tree counts as 4 levels high, so the circle fades its crown around a player behind it, also from a raised block.
- **Shadow:** the tree's own silhouette laid on the ground from the trunk base, moving with the sun (`TreeProp.get_shadow_caster()`, DayNight.md → "Shadows").
- **Wind** (owner's asks, 2026-12-12: "the trees should have a slight sway to them sometimes", then "dont have the whole tree sway unless its in the rainy wind - have only the leaves sway a bit, you can animate it"):
  - **Leaves rustle** in calm weather (clear, fog): now and then (3–9 s apart, `min_rustle_rest`–`max_rustle_rest`) a small wave runs through the crown's pixels from left to right once or twice (`min_rustles`–`max_rustles`), 0.1 s a frame (`rustle_frame_time`). The left side of the tree, the trunk and the bottom of the crown stay still (owner, 2026-12-12: "keep one side of the tree untouched, and then add a small wave through the tree's pixels"). Each tree starts at a random point and rolls its own times, so trees don't rustle together.
  - **In rain the whole crown sways without stopping** (owner, 2026-12-12: "when its raining, the trees should be constantly swaying, but not animating the wind anymore"): while `Wind.gusts` is above 0 the leaf wave stops and the crown leans back and forth, the top up to 1.5 px (`sway_distance` × gusts), one sway every 1.8 s (`sway_period`, each tree up to 15% faster or slower so they drift out of step), swelling between 60% and 100% wide every 7 s (`swell_period`). The trunk base stays still. Done with the sprite's skew, so pixel rows shift a pixel at a time.
  - The wind's speed (Weather.md → "Wind") runs both faster in rain. The shadow never moves (*working choice*: the numbers above).
- **Rustle frames:** `prop_trees_rustle.png` (`tools/sprite_gen/build_tree_rustle.py`) is made from `prop_trees.png`: one row per tree, frame 0 the tree as drawn, then 6 frames of the wave: in each row of the crown a 4 px band of pixels sits 1 px to the right (the pixel behind it doubled, the one in front dropped), the band a little further right each frame and leaning so it crosses the crown diagonally. The left edge never moves; the right edge moves 1 px as the wave leaves. It's what `tree.tscn` shows. Rerun it after `prop_trees.png` changes (also after an artist redraws the trees); an artist can also draw it by hand, in the same layout.

## Training dummy

`scenes/world/training_dummy.tscn` (root `TrainingDummy`, `scripts/world/training_dummy.gd`): something to walk up to and engage, for trying out combat (owner, 2026-12-12; Combat.md).

- **Look** (*working choice*): a burlap sack head with a straw tuft and stitched face, a wooden crossbar for arms with straw at the ends, a sack body with a red target painted on it and straw spilling under the rope, on a wooden post with a flared foot. Bark colours from the trees, navy outline all round. One 32×48 frame; the post meets the ground on row 46, in the middle of the frame.
- **Depth, solid, shadow:** like a tree: it sorts by the base of its post (`feet_offset` 14 px above it), only its foot is solid (8×5 px, `get_solids()`), and it casts its silhouette as a moving shadow (`get_shadow_caster()`). The Gym snaps it to the middle of its cell.
- **Not yet (TBD):** it doesn't react to hits, has no health and doesn't wobble.
- **Generator:** `tools/sprite_gen/build_training_dummy.py` (the art is a letter grid, `ART`; the outline is added around it).

## Adding art

- **A new grass decoration:** draw it in `grass_set()`, taking `lean` so it sways (it appears for dark grass too), rerun. `tile_grass_sway.png` grows a row for every two tiles.
- **A new ground (sand, stone path):** a new terrain in `TERRAIN_INFO`, a texture function, 47 edge tiles with `edge_tile()` and 6 more rows in `build_ground()`, then a value in `GymLayout.Ground` and a layout symbol. An animated ground goes in its own atlas source like water (`build_water()`).
- **A new tree:** a drawing function, a frame in `build_trees()` (widen the sheet), `TREES` in `build_tree_rustle.py` (rerun it), a `TreeProp.Variant` with its trunk size, a layout symbol in `GymLayout.TREE_CHARS`, and `vframes` in `tree.tscn`.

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
9. Water (2026-12-11): its colours; the sunken look drawn as a 4 px earth bank on the north side, thin side banks and a lip on the south; the bank's shadow on the water; ripples as small glints that shimmer in place (4 frames, 0.3 s each) rather than flowing; water in its own atlas source (`tile_water.png`) of the same tile set.
10. Houses (2026-12-11): half-timbered plaster on a stone footing, timber wall tops, plank floors, red shingle roof, windows in every other bay of the south wall.
11. Fences and gates (2026-12-11): squared posts with pointed caps, two outlined rails, slatted gate.
12. Grass sway (2026-12-11): only the decorated tiles sway, a quick 0.55 s gust after 6 s still, each from a random start.

Still open: flowing rivers (a current direction), shore details (reeds, lily pads, stones), bridges, more trees and bushes, tree sway, chimneys and other house details, house art for walls in other directions (a door in a north–south wall), seasons. (Time of day: DayNight.md.)
