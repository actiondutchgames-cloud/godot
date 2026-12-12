# World

The tile-based world: the grid everything stands on, how cells map to positions, and what decides where characters can go. Movement on the grid is in [CharacterController.md](CharacterController.md).

**Most of the world is still undecided.** This page records what exists (the movement test) and the questions to settle. Ask the owner before deciding anything marked **TBD**.

## Decided so far

| Decision | Value | Source |
|---|---|---|
| The world is tile based (a grid), but characters move **freely**, not tile to tile | Yes | Owner (2026-12-10) |
| What the grid is for | Spawning, pathfinding, AoE abilities, and blocking | Owner (2026-12-10) |
| Combat happens on a tactical grid with real-time movement and action | Yes | Owner (project kickoff) |
| Tile size | 32 px, one character per tile, the same as the sprite frame | Owner, for the movement test |
| Movement test space | 2D | Owner |
| Draw order | Y-sorted by the feet: whatever stands lower on screen draws in front. A wall below the player covers the player. | Owner (2026-12-10) |
| Wall edges depend on connections | A wall cell shows an edge only on sides that don't touch another wall (see "Wall shapes") | Owner (2026-12-10) |
| The game overall | 2D sprite characters in a 2.5D world, built with 2D nodes to start; layers for depth, 3D elements later | Owner (2026-12-10) |
| Height levels | Cells have a height. Walls are raised blocks you can stand on; ramps lead up onto them; ledges are one-way (drop down, can't climb); taller blocks show as walls stacked on walls | Owner (2026-12-10), built in the Gym |
| Height and the camera | Going up a level lifts the camera and makes the character slightly bigger, as a small effect to tune later | Owner (2026-12-10) |
| Doors and gates | Opened with F (interact). A door leads into a building, a gate through a fence. Closed ones block their cell | Owner (2026-12-10), built in the Gym |
| Going inside | Walking into a building hides its roof and darkens everything outside it; walking out shows the roof again | Owner (2026-12-10), built in the Gym |
| Ground and trees | Grass, dark grass (with flowers and strands), dirt paths, stairs and trees, as tiles and props; trees are walked behind | Owner asked for them (2026-12-11); how they're drawn: WorldArt.md |
| Water | Sits slightly below the surrounding ground, with a small ripple. Can't be walked into for now; swimming may come later | Owner (2026-12-11), built in the Gym (see "Water") |

## Grid conventions (used by the code today)

- **Cells** are `Vector2i`. (0, 0) is the top-left cell; x grows right and y grows **down**, so **south is +y**.
- **Cell to position:** a cell's centre is at `cell * 32 + (16, 16)` in the world node's space (`GridCharacter.cell_to_position`).
- **Point to cell:** `GridCharacter.position_to_cell(point)` gives the cell containing a point. A character's `cell` is the cell under its **feet** (14 px below its position).
- **Sprites:** a character's 32×32 frame is centred on its position. When placed on a cell (`place_at`) its feet are at the cell's centre, so the upper half of the sprite overlaps the cell above.
- **Neighbours:** 8-connected, for pathfinding later.
- **Draw order:** characters and walls share a y-sorted parent (`y_sort_enabled`). Each sorts at its base: a character's feet are 14 px below its position (row 30 of the 32 px frame), and a wall sorts at the bottom edge of its cell, raised by those same 14 px so the two compare correctly. With `TileMapLayer` later, the same is done with the tile's **Y Sort Origin**.
- **Blocking:** decided by one function, `can_enter(from_cell, to_cell) -> bool`, which the world gives each character. `from_cell` is the cell under the character's feet. Blocked cells are solid squares: a character's footprint box (12×8 px around the feet by default) can't move into them, and slides along them. The movement test blocks the grid edges and a few cells; the Gym uses height levels (below).
- **Height:** a second function, `elevation_at(point) -> float`, gives the ground height in levels (fractions on ramps).

## Height levels

Built in the Gym (`GymMap`). Every cell has a **height** in whole levels: 0 is the floor. Movement still happens on the flat grid; height only changes which moves are allowed and how things are drawn.

### Rules (`GymMap.can_enter`, worked out by `GymLayout.can_enter`)

| Move | Allowed? |
|---|---|
| Between cells of the same height | Yes. A raised block's top is walkable like floor. |
| Up or down a height difference | No: it's a wall (or a cliff edge from above) |
| Onto or off a **ramp** | Only at its two ends: the low end from a cell at the ramp's height, the high end from a cell one level up. Not from the sides. Ramps side by side (same direction and height) form one wider ramp. |
| Off a **ledge** | Yes, toward its drop direction, onto any lower cell (straight or diagonal). Climbing back up: no. |
| Into **water** | No (for now: see "Water") |
| Outside the map | No |

- A **ramp** goes up one level. Its height is the cell at its low end; the cell at its high end should be one level higher (a warning is printed if not).
- A **ledge** is a raised cell one level above the cell it drops onto. Walking off it hops down automatically.

### Drawing

The view looks down at an angle, so higher things are drawn further up the screen:
- A block's **top** is drawn `level_height` px (default 16, half a tile) higher per level.
- Its **front face** (south side) fills the gap down to the cell in front of it, as **one wall segment per level**, with a dark seam between segments. A height-2 block reads as a wall on top of a wall.
- A **ramp** is drawn as a sloped surface with step lines; east/west ramps show a triangle of wall under their front edge.
- A **ledge** has a grass lip on its drop side (other cliff edges have an earth lip), so edges you can jump down read apart from ones you can't (WorldArt.md → "Cliff faces and block tops"). Without art it's a gold lip.
- Tops lighten a little per level so heights read apart. All colours are placeholders.

**Draw order:** walls and characters are all y-sorted together, by the ground y of their feet, whatever their level. Each block is split into two sorted pieces:
- its **top** (and a ramp's surface) sorts just inside its **back** edge (`TOP_SORT_INSET`, 2 px), so characters standing on it draw over it, and characters behind it are covered;
- its **front face** (all its stacked segments) sorts just inside its **front** edge (`FACE_SORT_INSET`, 3 px), so a character in front of it always draws over the whole wall, head included.

Both insets must stay smaller than a character's collision half height (4 px), so a character touching a wall still sorts on the right side of it. The floor is drawn below everything (`FLOOR_Z_INDEX`, -2), so overlays can sit between floor and walls.

A character standing right behind a raised block is partly hidden: a level-1 wall leaves the head showing, level 2 and up hide the character completely (with the default 16 px `level_height`). The Gym's see-through circle shows the player through walls that hide them (Gym.md). Characters need an `ElevationView` component (CharacterController.md) to be drawn at their height.

With `TileMapLayer` later, the same idea needs tops and faces on separate y-sorted layers (or tiles) with different Y Sort Origins.

## Ground and trees

Built in the Gym (layout symbols in Gym.md), art and generator in [WorldArt.md](WorldArt.md).

- **Ground:** every floor cell has a ground: grass (default), dirt path (`:`), dark grass (`;`) or water (`~`, below). The Gym draws it on a `TileMapLayer` ("Ground", at `FLOOR_Z_INDEX`) with the tile set `assets/sprites/tiles/ground_tileset.tres`, edges and flowers picked by `TerrainPainter`. Ground is only looks for now: it doesn't change movement (terrain cost is still open, below).
- **Raised blocks** outdoors are grass-topped earth cliffs and **ramps** are stone stairs. The rules for both are unchanged.
- **Trees** (`T` leafy, `Y` pine) stand on floor cells. A tree sorts by its trunk base in the middle of its cell, so characters walk behind its crown, and only its trunk is solid (`GymMap.get_solids`). A tree takes the ground most of its side neighbours have, so a tree in dark grass stands in dark grass. The see-through circle fades a crown in front of the player.
- This is a first step toward real levels using `TileMapLayer` (open question below): the ground is already one. Walls, ramps and trees are still built as nodes from the layout.

## Water

Owner's ask (2026-12-11): water sits slightly below the ground around it, has a small ripple, and the player can't go on it for now (maybe later).

- **In the layout:** `~` is a water cell, a kind of ground (`GymLayout.Ground.WATER`, terrain 3 "Water" in the tile set). It is floor height (0); the "below" is only drawn, by the bank on its tiles (WorldArt.md → "Water").
- **Blocking:** `GymLayout.can_enter` never lets anyone into a water cell, so characters stop at the grass edge of the bank. It's checked by cell like every other rule, so the whole cell counts, grass fringe included.
- **Off the edge:** cells outside the room take the ground of the nearest cell inside it, so a river running off the map (the Gym's river crosses its north and south walls) has no bank at the edge.
- **Trees** never take water as their ground, and the player never starts in water.
- **Bridges:** `H` is a bridge cell: its ground is water (the river and its banks run under it) but `can_enter` lets characters onto it, at floor height. Only east-west bridges are drawn so far (WorldArt.md → "Bridges"). The Gym has one where the dirt path meets the river (row 9).

**Making it swimmable later.** The rule is one check at the top of `GymLayout.can_enter`. Swimming would need: who may swim (a character ability passed to `can_enter`, since it's per character), a swim animation, and the swimmer drawn sunk into the water (a negative `elevation_at` over water, or an `ElevationView` offset). Deep and shallow water (wading) would be two grounds. None of this is decided.

## Buildings, doors and fences

Built in the Gym (`GymMap`, layout symbols in Gym.md). Art: WorldArt.md → "Houses" and "Fences and gates".

- A **building** is a patch of indoor floor ringed by building walls (2 levels high by default) with at least one door. Its **roof** (`GymRoof`) covers its whole outline, ridge running east–west, and sorts just in front of its front wall (`ROOF_SORT_INSET`, 2.5 px), so it hides characters inside or behind the building. The see-through circle fades it too.
- **Inside** means standing on the building's indoor floor (`GymMap.building_at(cell)`). The doorway itself counts as outside.
- A **door** sits in a wall cell at floor height. It sorts at the cell's front edge, like a wall face, and so does the **lintel** (the wall above the opening, `door_height` = 26 px up), so a character walking through draws under the lintel. Closed: its cell is blocked. It swings **outward** (away from the indoor floor) on a hinge at its left (or top) jamb, to 80°, on the outer edge of its cell. Like a gate's, its panel is solid at rest and passes through characters while it swings.
- A **fence** is low (16 px) and sorts at the middle of its cell. It doesn't block its whole cell: its post and rails are thin **solids** on the line through the middle (`GymMap.get_solids`, `GridCharacter.get_solids`), so the player stops at the fence itself and can walk up to it from either side.
- A **gate** sits in a fence and sorts the same way, except that while its panel is swung toward the camera it sorts by the panel's front end. Its panel swings on its left (or top) post, away from whoever opens it, to 80° (not a full right angle), and swings back the same way when closed. Its posts are always solid; its panel (a row of small boxes along it) is solid only at rest, fully open or fully shut, and has no collision while it swings. If it comes to rest on a character, they're moved out to one side of it (`Door.get_rest_push`, applied with `GridCharacter.nudge`): the side their feet are on, or the other side if that's blocked.
- Doors and gates are entities (`scenes/world/door.tscn`, `gate.tscn`) made of components: see Architecture.md → "Components". `can_enter` refuses closed door cells before any height rule. Anyone still standing in a door's cell when it shuts is moved out of the cell to the side of the panel their feet are on, normally back inside (`Door.get_area_push`, applied by `GymMap` with `GridCharacter.nudge`), so nobody is left inside a blocked cell.
- **Going in:** an open door's opening is drawn dark and sorts in front of a character in the doorway, and the roof is still shown there, so the player disappears into the doorway. Once on the indoor floor the roof and the tops of the building's south wall (between the player and the camera) fade out; the south wall's outer face stays, and the south corners show an edge on their inner side so the side walls keep their edge. The see-through circle never shows while the player is in a building or its doorway.

Open: how real levels mark buildings and interiors (tiles, an area node, separate interior scenes), locks and keys, and whether doors that lead to another map (scene change) are an Openable variant.

## Wall shapes

Walls come in three kinds of shape, and every cell's look depends on which neighbours are also walls. The rule is the same for all of them: **a side gets an edge when the cell next to it (up, down, left or right) is not a wall.**

| Shape | What it is | Edges on its cells |
|---|---|---|
| **Large** | Any wall more than one tile thick | Only around the outside: bottom, bottom + left, left, left + top, top, top + right, right, right + bottom. Cells inside have no edges. Inner (concave) corners get a small corner edge. |
| **Thin** | One tile thick, running vertically or horizontally | Vertical: top + left + right at the top end, left + right along the middle, bottom + left + right at the bottom end. Horizontal: the same turned sideways. |
| **Single** | One cell on its own, like a pillar or a bush | All four sides |

- The **bottom edge** is the wall's front face, drawn below the top and darker than the other edges (4 px). Since height levels (below) it is one segment of `level_height` (16 px) per level, and the top is raised by the same amount, so walls read as raised blocks in the 2.5D view. Edges are drawn where the neighbour is **lower**, which for flat walls is the same as "not a wall".
- With `TileMapLayer` later, this is what a **terrain set** in "Match Sides" mode does automatically (plus corners for inner corners): one tile per edge combination, picked by Godot as walls are painted.
- Wall art: outdoor walls in the Gym are grassy cliffs (WorldArt.md → "Cliff faces and block tops"); building walls are half-timbered (WorldArt.md → "Houses"); the movement test still uses flat placeholder colours.

## The movement test world

In `scenes/tests/grid_movement_test.tscn`:
- A 16×10 grid drawn in code: a light and dark checkerboard (`#c9d4b0` / `#bcc8a2`) with grid lines (`#a7b48c`).
- Walls of each shape (a large L-shaped block, a thin vertical and a thin horizontal wall, three pillars) as placeholder blocks, to test edges, sliding and draw order. They are y-sorted with the character in a `World` node. No tiles or art yet. It's a stand-in until the real world format is chosen.

## Open questions (TBD)

### Representation

- **2D grid format:** the world is 2D (see Architecture.md → "2.5D approach"). Does it use `TileMapLayer`, a custom grid class, or both?
- **Grid data:** where walkability, terrain type and costs live: in the tile set (custom data layers), a separate grid resource, or both.
- **Size:** levels as separate scenes (towns, dungeons, routes), or one large streamed world?

### Tiles and terrain

- **Tile art:** a first pass exists (WorldArt.md), with working choices to confirm. Water is in (still and blocking). Indoor floors and buildings are still to do.
- **Layers:** ground, decoration, things drawn above characters (tree tops, roofs), collision.
- **Elevation in gameplay:** height levels exist for movement (above). Does height also matter for combat, such as range, line of sight or AoE that hits only one level?
- **Pathfinding with height:** AI paths need to follow the same `can_enter` rules (ramps, one-way ledges).
- **Terrain effects:** movement cost, hazards, cover.

### Occupancy and rules

- **Sharing cells:** with free movement several characters can stand in one cell. Do characters block each other at all, and does a cell ever count as "occupied" (for spawning or pathfinding)?
- **Corner cutting:** the player's box can't squeeze between two diagonally touching blocked cells. Should paths for AI allow diagonal steps past corners?

### Combat

- **Same grid?** Does combat use the world grid as-is, or switch to a separate battle grid or arena?
- **Coordinates:** how combat positions map to world cells.

### Transitions

- **Between areas:** map edges, fades, and doors that lead to another map. Doors into buildings on the same map exist (above).
- **Saving:** how the current area and the player's cell are stored in save files.

When any of these is decided, record it in the "Decided so far" table and the decision log in Architecture.md.
