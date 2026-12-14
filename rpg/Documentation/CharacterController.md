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
| Dodge roll | **Space** (pad B): a short roll with a window where hits miss; asked for 2026-12-12 to test netfox. Distance, timing and the roll art are placeholders (TBD) |
| Space | 2D (see Architecture.md → "2.5D approach") |
| Tile size | 32 px |

Working assumptions (stated to the owner, change if wanted): blocked cells are solid walls the character slides along; walk and run speeds match the old tile steps.

**Height levels (2026-12-10):** the owner asked for one-way ledges (drop down, can't climb), ramps up onto walls, and a camera and character-size change per level. The world decides the rules (World.md → "Height levels"); `GridCharacter` tracks its `elevation` and `level`, and the `ElevationView` component draws it at that height. Working assumption: walking off a ledge hops down automatically (no jump button).

**Feet, not centre (2026-12-10):** the owner asked that the character's feet decide where it stops, not the centre of its sprite. The collision box is a small footprint around the feet, and `cell` and `elevation` are taken at the feet. So the head can overlap a wall behind the character, ramps and ledges trigger where the feet are, and behind a level-1 wall the head still shows while a level-2 wall hides the character completely.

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
| `dodge` | — | Optional `DodgeComponent` (below): the roll `step()` starts when asked |
| `tile_size` | 32 | Pixels per tile |
| `walk_speed` | 128 px/s | One tile per 0.25 s, the old walk step |
| `run_speed` | 200 px/s | One tile per 0.16 s, the old run step |
| `feet_offset` | 14 px | From the node's position (the sprite's centre) down to the feet (row 30 of the frame). Collision, `cell` and `elevation` all use the feet. |
| `collision_half_size` | (6, 4) | Half the size of the footprint box, centred on the feet, that can't overlap blocked cells |

### Other members

| Member | Purpose |
|---|---|
| `cell: Vector2i` | The cell under the character's feet, updated every frame. Use it for spawning, pathfinding and AoE checks. |
| `facing: StringName` | `s, se, e, ne, n, nw, w, sw` |
| `velocity: Vector2` | What the character actually moved last frame (px/s), after blocking |
| `can_enter: Callable` | `func(from_cell: Vector2i, to_cell: Vector2i) -> bool`. May the character, standing in `from_cell`, move into `to_cell`? Taking both cells allows one-way moves (ledges) and ramps. Defaults to always true. |
| `elevation_at: Callable` | `func(point: Vector2) -> float`. Ground height in levels at a point; fractions part way up a ramp. Defaults to 0 (flat). |
| `get_solids: Callable` | `func(area: Rect2) -> Array[Rect2]`. Solid rectangles (parent space) near an area, for things thinner than a cell such as fence rails and gates. The footprint stops at them. Defaults to none. |
| `step(delta, direction, running, wants_dodge = false)` | One step of movement (below). Called by the character itself every frame while `steps_itself`, or by netfox on fixed ticks in a networked game |
| `steps_itself: bool` | True (default): the character steps itself each frame from `move_direction` and `is_running`. False in a networked game (`RollbackMovementComponent` steps it) |
| `gait: StringName`, `gait_scale: float` | The movement animation the last step chose (`IDLE`, `WALK`, `RUN` or the roll's) and its speed. Shown whenever no action plays |
| `step_by(offset, delta)` | Moves like a walk (blocking, solids) and sets `velocity`. For movements that take over from walking, like the roll |
| `refresh_ground()` | Works out `cell` and `elevation` again after the position was set from outside (netfox restoring or smoothing it) |
| `nudge(offset)` | Moves the character right away by `offset`, still stopping at blocked cells and solids. Used to push it, e.g. out of a gate that closed on it. |
| `elevation: float` | Ground height under the feet, in levels. Updated every frame. |
| `level: int` | `elevation` rounded to a whole level |
| `signal level_changed(old_level, new_level)` | Emitted when `level` changes (walking up a ramp, dropping off a ledge, `place_at`) |
| `get_feet_position() -> Vector2` | Where the feet are, in the parent's space |
| `get_global_feet_position() -> Vector2` | Where the feet are, in global coordinates |
| `place_at(cell)` | Teleport so the feet are at a cell's centre (spawning). Emits `cell_changed` if the cell is different. |
| `is_moving() -> bool` | True if the character moved last frame |
| `cell_to_position(cell) -> Vector2` | Centre of a cell in the parent's space |
| `position_to_cell(point) -> Vector2i` | The cell containing a point |
| `signal cell_changed(old_cell, new_cell)` | Emitted when the character's feet move into another cell, by walking or by `place_at` |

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

`step()` only changes state (position, `facing`, `velocity`, `gait`), never the sprite: the sprite is set from that state every frame in `_process()`. That's what lets netfox replay old steps when the host corrects a client (Netcode.md) without the animation stuttering.

0. If the character has a `dodge` and a roll is asked for and ready, or one is under way, the roll moves the character instead (see `DodgeComponent`) and the rest is skipped.
1. Each step, if the steering is zero, the character stands idle.
2. Otherwise `facing` turns to the nearest direction, even if the character is then blocked. While `facing_target` is set (a locked combat target, Combat.md), it faces that instead, moving or standing, so the character walks sideways or backwards around it.
3. The character moves `direction × speed × delta`, one axis at a time (x, then y). On each axis, if its collision box would newly overlap a cell where `can_enter(feet cell, that cell)` is false, it stops at that cell's edge. Moving the axes separately is what lets it **slide along walls** when moving diagonally into them. Only cells the box is entering are checked, not ones it already overlaps, so a character standing across a ledge or the end of a ramp (which was allowed when it stepped there) is never pushed back. Then the box stops at the first solid from `get_solids` on its path (the whole path is checked, so a fast step can't skip a thin rail). If something moved into it so it already overlaps a solid, it can only move out on the side it's on, never through.
4. Long moves (a slow frame) are split into pieces of at most half a tile, so nothing can skip through a wall.
5. `cell` is updated, and `cell_changed` is emitted if it changed. `elevation` and `level` are updated from `elevation_at`, and `level_changed` is emitted if the level changed.
6. If the character didn't move at all (pushing straight into a wall), it plays idle, facing the wall.

### Animation

- It plays `idle_<facing>`, `walk_<facing>` or `run_<facing>` from the `SpriteFrames` that `CharacterSpriteBaker.bake_sprite_frames()` builds.
- When switching between walk and run, or turning, it keeps the same point in the step cycle (frame 4 of 8 walking becomes frame 3 of 6 running), so the feet don't jump. Starting to move or stopping begins the new animation at its first frame.
- Idle plays at `idle_speed_scale` (1.0 by default). An NPC (`Npc`) sets it to a random value within `idle_speed_variation` (±15%) and starts its idle at a random frame, so NPCs standing together don't breathe in step. The player keeps 1.0.
- `animation` holds what is playing (`CharacterSheet.IDLE`, `WALK`, `RUN`, an action, or the roll's), whatever the facing; components such as `DustPuffs` read it. `gait` is what movement chose; `animation` is what's shown.
- With an analog stick pushed part way, the animation slows down by the same amount (`speed_scale`), so the feet don't slide.
- **Speeds are tuned together:** at the default speeds one walk cycle (16 fps × 8 frames) covers two tiles, as does one run cycle (18 fps × 6 frames). Change the speeds and the fps in `CharacterSheet.ANIMATIONS` together, or the feet will slide.

### Actions

`play_action(action_name, hold = false)` plays `CharacterSheet.JUMP`, `HIT`, `CROUCH`, `CLIMB` or `DIE` in place, facing the way the character faces. While an action plays, `action` holds its name, and the character doesn't move: whoever steps it passes no steering (the character itself while `steps_itself`, `PlayerNetInput` in a networked game). `step()` doesn't look at `action`, so the host never holds a player still because of an action it only heard about. Without `hold` the action ends when its animation does (a jump, a hit); with `hold` it stays until `stop_action()` (crouching while a key is held, climbing, lying dead). Either way `action_finished(action_name)` is emitted, and walking and idling take over. Starting another action replaces the current one. The animations are cosmetic: a jump doesn't leave the ground in the game yet, and nothing deals hits yet.

`play_gesture(gesture_name)` plays a *gesture* (`CharacterSheet.ATTACK`, the auto attack's swing; `AttackView`, Combat.md) instead: it shows in place of standing or walking but doesn't stop the character, which keeps moving and turning (a turn mid-swing carries on from the same frame in the new direction). `gesture` holds its name until its animation ends. While `is_combat_ready` is set (the weapons in hand, `EquipmentLook`), standing shows `CharacterSheet.READY`, the combat stance, instead of idle; like the gesture it only changes what's drawn. It's skipped during an action or a dodge roll, and either one starting ends it. Like the sprite it isn't networked state: each game plays it from the attack event.

### Networked (netfox)

In a networked game every player's character is stepped by netfox on fixed ticks, 30 a second (`steps_itself` off): `RollbackMovementComponent._rollback_tick()` calls `step()` with that tick's `PlayerNetInput`. The host does this for everyone; each player's own game also does it for its own character at once, and replays from the host's state when that arrives. netfox saves and restores the state `step()` changes (position, facing, velocity, gait, gait_scale, the dodge's three timers), so anything new that `step()` changes and that must carry over to the next step has to be added to that list (`PlayerReplicator.STATE_PROPERTIES`). The position is smoothed between ticks (netfox's `TickInterpolator`), and `cell` and `elevation` follow the smoothed position. Actions (a jump, a crouch) on other players' characters are only shown (`RemoteCharacterComponent`). See Multiplayer.md and Netcode.md.

## `DodgeComponent` (component)

`scripts/components/movement/dodge_component.gd`, extends `CharacterComponent`. The dodge roll, on the player (and on other players' characters, so the host can roll them).

- `request()` asks for a roll; the next step takes it (`take_request()`). The Gym calls it when Space (or pad B) is pressed (`MoveInput.is_dodge_held()`).
- `step(delta, steering, wants_roll)` is called from `GridCharacter.step()`. A roll starts if asked and the cooldown is over, in the steering direction, or the way the character faces when standing still. It covers `distance` (80 px, 2.5 tiles) in `duration` (0.3 s) at an even speed, stopping at walls and solids like a walk, and turns the character to face it.
- `is_invulnerable()` is true for the first `invulnerable_time` (0.2 s) of the roll: hits should miss then. The sprite flickers meanwhile. Hits must check it inside a netfox tick, so a roll the host learns of late still counts (Netcode.md → generous dodge rule). Nothing deals hits yet.
- After a roll ends, `cooldown` (0.4 s) must pass before the next.
- State netfox saves: `time_left`, `cooldown_left`, `direction`.
- **Art:** plays the roll animation (`CharacterSheet.ROLL`, columns 44–49; CharacterArt.md → Sheet layout), sped up or slowed so its 6 frames fill `duration`.

## Hooking up a character

1. **Nodes:** a `Node2D` with `grid_character.gd`, and an `AnimatedSprite2D` child assigned to `sprite`.
2. **Sprite frames:** `sprite.sprite_frames = CharacterSpriteBaker.bake_sprite_frames(appearance, options)`. Re-bake only when the look changes.
3. **Blocking and height:** set `can_enter` and `elevation_at` from the world (see World.md). In the Gym these are `GymMap.can_enter` and `GymMap.elevation_at`, plus `GymMap.get_solids` for fences and gates.
4. **Drawing at height:** add an `ElevationView` child (see below) with `character` pointing at the character, and its `level_height` matching the map. Without it, a character on a raised level is drawn at floor height.
5. **Shadow and dust (optional):** add a `GroundShadow` and a `DustPuffs` child (see "Shadow and dust" below) with `character` pointing at the character, and `elevation_view` at its `ElevationView` if it has one.
6. **Start position:** call `place_at(start_cell)`. (Without it, the character keeps the position set in the editor; `cell` is worked out from it.)
7. **Each frame:** set `move_direction` and `is_running` from input or AI. For AI following a path of cells, point `move_direction` at the next cell's centre (`cell_to_position(next) - get_feet_position()`).
8. **Pixel art:** set **Nearest** texture filtering (the test scene sets it on its root node).
9. **Camera:** if a camera follows the character from a parent's `_process`, make the character move first (`process_priority = -1` on the character), or the camera lags a frame behind. The Gym does this.

## `ElevationView` (component)

`scripts/characters/elevation_view.gd`, `class_name ElevationView`, extends `CharacterComponent` (the base for components that act on a `GridCharacter`). The first component in the project (Architecture.md → "Components"). It only changes how the character looks; movement is untouched.

- Raises the sprite by `elevation × level_height` pixels.
- Scales the sprite up a little per level, so lower areas look further away.
- Turns a sudden drop (stepping off a ledge) into a short hop instead of a jump cut.

| Setting | Default | Notes |
|---|---|---|
| `character` | — | The `GridCharacter` to draw |
| `level_height` | 16 px | Must match the map's `level_height` (the Gym copies it over) |
| `scale_per_level` | 0.05 | 5% bigger per level. 0 turns it off. At 3× zoom a small non-whole scale can make pixels uneven; try 0 or larger steps if it looks shimmery. |
| `drop_duration` | 0.22 s | Time for a one-level drop; longer drops take a little longer |
| `hop_height` | 6 px | Arc above the straight line down |

`shown_elevation` is the height it is drawing at right now (eases during a drop). `hop_offset` is how many pixels a hop lifts the sprite above that right now, and `get_ground_offset()` is where the ground under the character is drawn (the sprite's offset without the hop). Signal `landed` fires when a hop touches down.

## Shadow and dust

Two small components that make characters sit on the ground. The art and its rules are in [CharacterArt.md](CharacterArt.md) → "Ground shadow and dust". Both extend `CharacterComponent` and take an optional `elevation_view`: an explicit, Inspector-set link to the character's `ElevationView`, like `character` itself, so they follow raised ground and hops. Without it they stay at floor height.

**`GroundShadow`** (`scripts/characters/ground_shadow.gd`): adds a Sprite2D as the character's first child, so the shadow draws under the sprite and sorts with the character. It sits on the ground the character is drawn on, scales with the sprite on higher levels, and shrinks a little during a hop (`shrink_per_pixel`, 0.03).

**`DustPuffs`** (`scripts/characters/dust_puffs.gd`): a puff starts behind the feet on each frame where a running foot lands (`CharacterSheet.STEP_FRAMES`), alternating left and right foot, and drifts back. Landing a hop kicks up two puffs to the sides. The puffs are a pool of `pool_size` (6) Sprite2Ds built once and added next to the character (its parent), so they stay where they were kicked up and y-sort with everything else; they are freed with the component.

| Setting | Default | Notes |
|---|---|---|
| `frame_time` | 0.07 s | Per puff frame (4 frames) |
| `drift_speed` | 14 px/s | Backwards from the run |
| `spawn_offset` | (4, 3) | Pixels behind and beside the feet |
| `pool_size` | 6 | Puffs showing at once; the oldest is reused |

## Test scene

`scenes/tests/grid_movement_test.tscn` (script `scripts/tests/grid_movement_test.gd`):
- A 16×10 checkerboard grid. The edges and a few darker cells block movement, so you can try sliding along walls. The camera follows at 3× zoom.
- **Controls:**
  - Arrows or WASD move (two keys for a diagonal); a gamepad's left stick moves at any angle and speed.
  - Hold Shift to run.
  - R gives a random look; T resets it.
  - ` (backtick / tilde) hides or shows the help line (`HelpLabel`, input action `toggle_cheat_menu`; in the Gym it opens the cheat menu in debug builds).
- **Input:** keys and the stick are read directly (`Input.is_physical_key_pressed`, `Input.get_joy_axis`), because `project.godot` has no movement input actions yet and shouldn't be edited without asking. The one input action so far is `toggle_cheat_menu` (owner, 2026-12-12 as `toggle_help`, renamed 2026-12-14).

## Open questions (TBD)

- **Input actions** for the rest of the controls in Project Settings (`toggle_cheat_menu` is the first; rebindable keys, a gamepad run button, maybe click-to-move). This needs the owner's OK to edit `project.godot`.
- **Collision:** keep the grid-based blocking, or move to `CharacterBody2D` and physics shapes (for example once levels use `TileMapLayer` collision, or for non-square obstacles)?
- **Characters blocking each other:** can characters walk through each other, push, or block?
- **Ledges:** automatic hop when walking off (current), or a jump button? Can NPCs and enemies drop off ledges too?
- **Combat:** is combat movement free too, or does it snap to cells? How do AoE abilities decide who is inside (centre cell or whole box)?
- **NPC and AI control:** paths (A* on the grid), schedules, following the player.
