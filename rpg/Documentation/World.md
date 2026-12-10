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

## Grid conventions (used by the code today)

- **Cells** are `Vector2i`. (0, 0) is the top-left cell; x grows right and y grows **down**, so **south is +y**.
- **Cell to position:** a cell's centre is at `cell * 32 + (16, 16)` in the world node's space (`GridCharacter.cell_to_position`).
- **Point to cell:** `GridCharacter.position_to_cell(point)` gives the cell containing a point. A character's `cell` is the cell under its centre.
- **Sprites:** a character's 32×32 frame is centred on its position. When placed on a cell (`place_at`) it fills the tile exactly, with the feet on the tile's bottom rows.
- **Neighbours:** 8-connected, for pathfinding later.
- **Draw order:** characters and walls share a y-sorted parent (`y_sort_enabled`). Each sorts at its base: a character's feet are 14 px below its position (row 30 of the 32 px frame), and a wall sorts at the bottom edge of its cell, raised by those same 14 px so the two compare correctly. With `TileMapLayer` later, the same is done with the tile's **Y Sort Origin**.
- **Blocking:** decided by one function, `can_enter(cell) -> bool`, which the world gives each character. Blocked cells are solid squares: a character's collision box (12×12 px by default) can't overlap them, and slides along them. The movement test blocks the grid edges and a few cells.

## Wall shapes

Walls come in three kinds of shape, and every cell's look depends on which neighbours are also walls. The rule is the same for all of them: **a side gets an edge when the cell next to it (up, down, left or right) is not a wall.**

| Shape | What it is | Edges on its cells |
|---|---|---|
| **Large** | Any wall more than one tile thick | Only around the outside: bottom, bottom + left, left, left + top, top, top + right, right, right + bottom. Cells inside have no edges. Inner (concave) corners get a small corner edge. |
| **Thin** | One tile thick, running vertically or horizontally | Vertical: top + left + right at the top end, left + right along the middle, bottom + left + right at the bottom end. Horizontal: the same turned sideways. |
| **Single** | One cell on its own, like a pillar or a bush | All four sides |

- The **bottom edge** is the wall's front face and is taller (8 px) and darker than the other edges (4 px), so walls read as raised blocks in the 2.5D view.
- With `TileMapLayer` later, this is what a **terrain set** in "Match Sides" mode does automatically (plus corners for inner corners): one tile per edge combination, picked by Godot as walls are painted.
- Wall art itself (colours, texture, outline) is still **TBD**; the test scene uses flat placeholder colours.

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

- **Tile art:** style, palette and how it contrasts with characters. See ArtStyle.md → open questions.
- **Layers:** ground, decoration, things drawn above characters (tree tops, roofs), collision.
- **Elevation and height:** does height matter for tactics or line of sight?
- **Terrain effects:** movement cost, hazards, cover.

### Occupancy and rules

- **Sharing cells:** with free movement several characters can stand in one cell. Do characters block each other at all, and does a cell ever count as "occupied" (for spawning or pathfinding)?
- **Corner cutting:** the player's box can't squeeze between two diagonally touching blocked cells. Should paths for AI allow diagonal steps past corners?

### Combat

- **Same grid?** Does combat use the world grid as-is, or switch to a separate battle grid or arena?
- **Coordinates:** how combat positions map to world cells.

### Transitions

- **Between areas:** doors, map edges, fades.
- **Saving:** how the current area and the player's cell are stored in save files.

When any of these is decided, record it in the "Decided so far" table and the decision log in Architecture.md.
