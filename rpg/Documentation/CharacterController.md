# Character Controller

How characters move: freely in any direction over the grid, walking or running, with the matching 8-direction animation. The grid itself is described in [World.md](World.md); the sprites in [CharacterArt.md](CharacterArt.md).

Anything marked **TBD** is open; ask the owner before deciding it.

## Owner decisions

| Decision | Value |
|---|---|
| Movement style | **Free movement in any direction** (keyboard gives 8 directions, an analog stick any angle). Not tied to tiles. (2026-12-10) |
| Facing | The sprite faces the nearest of the 8 drawn directions. No new art needed. (2026-12-10) |
| The grid | Still there, for spawning, pathfinding and AoE abilities, and for blocking. (2026-12-10) |
| Run | Hold **Shift**: faster, with the run animation |
| Space | 2D (see Architecture.md → "2.5D approach") |
| Tile size | 32 px |

Working assumptions (stated to the owner, change if wanted): blocked cells are solid walls the character slides along; walk and run speeds match the old tile steps.

## `GridCharacter`

`scripts/characters/grid_character.gd`, `class_name GridCharacter`, extends `Node2D`. The name stays because the character still lives on the grid (it always knows its `cell`), even though it no longer steps tile to tile.

It owns movement, blocking and animation; it does **not** read input. Whatever controls it (the player, AI, a cutscene) sets two values every frame:

| Property | Type | Meaning |
|---|---|---|
| `move_direction` | `Vector2` | Direction to move. Length 1 = full speed, shorter = slower (analog stick part way), longer is cut to 1. Zero = stand still. Keyboard input should be normalized so diagonals aren't faster. |
| `is_running` | `bool` | Run instead of walk |

### Settings (`@export`)

| Setting | Default | Notes |
|---|---|---|
| `sprite` | — | The `AnimatedSprite2D` to drive |
| `tile_size` | 32 | Pixels per tile |
| `walk_speed` | 128 px/s | One tile per 0.25 s, the old walk step |
| `run_speed` | 200 px/s | One tile per 0.16 s, the old run step |
| `collision_half_size` | (6, 6) | Half the size of the box, centred on the character, that can't overlap blocked cells |

### Other members

| Member | Purpose |
|---|---|
| `cell: Vector2i` | The cell under the character's centre, updated every frame. Use it for spawning, pathfinding and AoE checks. |
| `facing: StringName` | `s, se, e, ne, n, nw, w, sw` |
| `velocity: Vector2` | What the character actually moved last frame (px/s), after blocking |
| `can_enter: Callable` | `func(cell: Vector2i) -> bool`. Return false for walls and edges. Defaults to always true. |
| `place_at(cell)` | Teleport to a cell's centre (spawning). Emits `cell_changed` if the cell is different. |
| `is_moving() -> bool` | True if the character moved last frame |
| `cell_to_position(cell) -> Vector2` | Centre of a cell in the parent's space |
| `position_to_cell(point) -> Vector2i` | The cell containing a point |
| `signal cell_changed(old_cell, new_cell)` | Emitted when the character's centre moves into another cell, by walking or by `place_at` |

### Directions

The grid's y axis points **down**, so south is +y. `CharacterSheet.DIRECTION_VECTORS` maps names to steps:

| | | |
|---|---|---|
| nw (−1,−1) | n (0,−1) | ne (1,−1) |
| w (−1,0) | · | e (1,0) |
| sw (−1,1) | s (0,1) | se (1,1) |

- `CharacterSheet.nearest_direction(v: Vector2)` snaps any vector to the nearest of the eight (to the nearest 45°). This is what free movement uses for facing.
- `CharacterSheet.direction_from_vector(v: Vector2i)` turns a grid step into a direction (signs only). Useful for pathfinding steps.

### How movement works

1. Each frame, if `move_direction` is zero, the character stands idle.
2. Otherwise `facing` turns to the nearest direction, even if the character is then blocked.
3. The character moves `direction × speed × delta`, one axis at a time (x, then y). On each axis, if its collision box would overlap a cell where `can_enter` is false, it stops at that cell's edge. Moving the axes separately is what lets it **slide along walls** when moving diagonally into them.
4. Long moves (a slow frame) are split into pieces of at most half a tile, so nothing can skip through a wall.
5. `cell` is updated, and `cell_changed` is emitted if it changed.
6. If the character didn't move at all (pushing straight into a wall), it plays idle, facing the wall.

### Animation

- It plays `idle_<facing>`, `walk_<facing>` or `run_<facing>` from the `SpriteFrames` that `CharacterSpriteBaker.bake_sprite_frames()` builds.
- When switching between walk and run, or turning, it keeps the same point in the step cycle (frame 2 of 4 walking becomes frame 3 of 6 running), so the feet don't jump.
- With an analog stick pushed part way, the animation slows down by the same amount (`speed_scale`), so the feet don't slide.
- **Speeds are tuned together:** at the default speeds one walk cycle (8 fps × 4 frames) covers two tiles, as does one run cycle (18 fps × 6 frames). Change the speeds and the fps in `CharacterSheet.ANIMATIONS` together, or the feet will slide.

## Hooking up a character

1. **Nodes:** a `Node2D` with `grid_character.gd`, and an `AnimatedSprite2D` child assigned to `sprite`.
2. **Sprite frames:** `sprite.sprite_frames = CharacterSpriteBaker.bake_sprite_frames(appearance, options)`. Re-bake only when the look changes.
3. **Blocking:** set `can_enter` to check the world (see World.md).
4. **Start position:** call `place_at(start_cell)`. (Without it, the character keeps the position set in the editor; `cell` is worked out from it.)
5. **Each frame:** set `move_direction` and `is_running` from input or AI. For AI following a path of cells, point `move_direction` at the next cell's centre (`cell_to_position(next) - position`).
6. **Pixel art:** set **Nearest** texture filtering (the test scene sets it on its root node).
7. **Camera:** if a camera follows the character from a parent's `_process`, make the character move first (`process_priority = -1` on the character), or the camera lags a frame behind. The Gym does this.

## Test scene

`scenes/tests/grid_movement_test.tscn` (script `scripts/tests/grid_movement_test.gd`):
- A 16×10 checkerboard grid. The edges and a few darker cells block movement, so you can try sliding along walls. The camera follows at 3× zoom.
- **Controls:**
  - Arrows or WASD move (two keys for a diagonal); a gamepad's left stick moves at any angle and speed.
  - Hold Shift to run.
  - R gives a random look; T resets it.
- **Input:** keys and the stick are read directly (`Input.is_physical_key_pressed`, `Input.get_joy_axis`), because `project.godot` has no input actions yet and shouldn't be edited without asking.

## Open questions (TBD)

- **Input actions** in Project Settings (rebindable keys, a gamepad run button, maybe click-to-move). This needs the owner's OK to edit `project.godot`.
- **Collision:** keep the grid-based blocking, or move to `CharacterBody2D` and physics shapes (for example once levels use `TileMapLayer` collision, or for non-square obstacles)?
- **Characters blocking each other:** can characters walk through each other, push, or block?
- **Collision box size and position:** centred on the sprite for now. Should it sit at the feet instead, so heads can overlap walls above them?
- **Combat:** is combat movement free too, or does it snap to cells? How do AoE abilities decide who is inside (centre cell or whole box)?
- **NPC and AI control:** paths (A* on the grid), schedules, following the player.
